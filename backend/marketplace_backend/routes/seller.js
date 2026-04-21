import express from 'express';
import { pool } from '../db.js';
import { verifyFirebaseToken } from '../auth.js';
import axios from 'axios';

const router = express.Router();

/**
 * POST /connect
 * Connect seller to marketplace using Firebase authentication
 * Creates new user if doesn't exist, returns existing user otherwise
 */
router.post('/connect', verifyFirebaseToken, async (req, res) => {
  const { firebase_uid, email, display_name } = req.user;

  try {
    // Check if user already exists
    const existingUser = await pool.query(
      'SELECT id, firebase_uid, email, display_name, created_at FROM users WHERE firebase_uid = $1',
      [firebase_uid]
    );

    if (existingUser.rows.length > 0) {
      // User exists, return profile
      return res.json({
        data: existingUser.rows[0]
      });
    }

    // User doesn't exist, create new user
    const newUser = await pool.query(
      'INSERT INTO users (firebase_uid, email, display_name) VALUES ($1, $2, $3) RETURNING id, firebase_uid, email, display_name, created_at',
      [firebase_uid, email, display_name]
    );

    res.json({
      data: newUser.rows[0]
    });
  } catch (error) {
    console.error('Error in /connect:', error);
    res.status(500).json({
      error: 'DatabaseError',
      message: 'Failed to connect user to marketplace'
    });
  }
});

/**
 * POST /generate-ai
 * Generate AI content for product using AI Service
 * Forwards request to AI Service and returns combined results
 */
router.post('/generate-ai', verifyFirebaseToken, async (req, res) => {
  const { name, category, base_description, image_url } = req.body;

  // Validate required fields
  const missingFields = [];
  if (!name) missingFields.push('name');
  if (!category) missingFields.push('category');
  if (!base_description) missingFields.push('base_description');
  if (!image_url) missingFields.push('image_url');

  if (missingFields.length > 0) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Missing required fields',
      details: { missing: missingFields }
    });
  }

  // Call AI Service with retry logic
  async function callAIService(retries = 2) {
    for (let attempt = 0; attempt <= retries; attempt++) {
      try {
        const response = await axios.post(
          `${process.env.AI_SERVICE_URL}/generate-content`,
          {
            name,
            category,
            base_description,
            image_url
          },
          { 
            timeout: 15000,
            headers: { 'Content-Type': 'application/json' }
          }
        );
        return response.data;
      } catch (error) {
        if (attempt === retries) {
          throw new Error('AI Service unavailable after retries');
        }
        await new Promise(resolve => setTimeout(resolve, 1000 * (attempt + 1)));
      }
    }
  }

  try {
    const aiResult = await callAIService();
    
    res.json({
      data: aiResult
    });
  } catch (error) {
    console.error('Error calling AI Service:', error);
    res.status(503).json({
      error: 'ServiceUnavailable',
      message: 'AI service is temporarily unavailable'
    });
  }
});

/**
 * POST /product/create
 * Create a new product (authenticated sellers only)
 * Initializes analytics record for the product
 */
router.post('/product/create', verifyFirebaseToken, async (req, res) => {
  const { name, description, price, image_url, status = 'draft' } = req.body;

  // Validate required fields
  const missingFields = [];
  if (!name) missingFields.push('name');
  if (!price) missingFields.push('price');
  if (!description) missingFields.push('description');
  if (!image_url) missingFields.push('image_url');

  if (missingFields.length > 0) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Missing required fields',
      details: { missing: missingFields }
    });
  }

  // Validate price
  const priceNum = parseFloat(price);
  if (isNaN(priceNum) || priceNum < 0) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Price must be a non-negative number'
    });
  }

  // Validate image_url is HTTPS
  if (!image_url.startsWith('https://')) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Image URL must be a valid HTTPS URL'
    });
  }

  // Get seller_id from authenticated user
  const { firebase_uid } = req.user;

  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    // Get seller's user ID
    const userResult = await client.query(
      'SELECT id FROM users WHERE firebase_uid = $1',
      [firebase_uid]
    );

    if (userResult.rows.length === 0) {
      await client.query('ROLLBACK');
      return res.status(401).json({
        error: 'Unauthorized',
        message: 'User not found. Please connect to marketplace first.'
      });
    }

    const seller_id = userResult.rows[0].id;

    // Create product
    const productResult = await client.query(
      `INSERT INTO products (seller_id, name, description, price, image_url, status) 
       VALUES ($1, $2, $3, $4, $5, $6) 
       RETURNING id, seller_id, name, description, price, image_url, status, created_at`,
      [seller_id, name, description, priceNum, image_url, status]
    );

    const product = productResult.rows[0];

    // Initialize analytics record
    await client.query(
      `INSERT INTO analytics (product_id, views, clicks, purchases) 
       VALUES ($1, 0, 0, 0)`,
      [product.id]
    );

    await client.query('COMMIT');

    res.json({
      data: product
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('Error in POST /product/create:', error);
    res.status(500).json({
      error: 'DatabaseError',
      message: 'Failed to create product'
    });
  } finally {
    client.release();
  }
});

/**
 * GET /analytics
 * Get analytics for all products owned by authenticated seller
 * Includes views, clicks, purchases, revenue, and conversion rate
 */
router.get('/analytics', verifyFirebaseToken, async (req, res) => {
  const { firebase_uid } = req.user;

  try {
    // Get seller's user ID
    const userResult = await pool.query(
      'SELECT id FROM users WHERE firebase_uid = $1',
      [firebase_uid]
    );

    if (userResult.rows.length === 0) {
      return res.status(401).json({
        error: 'Unauthorized',
        message: 'User not found'
      });
    }

    const seller_id = userResult.rows[0].id;

    // Get analytics for all seller's products
    const analyticsResult = await pool.query(
      `SELECT 
        p.id as product_id,
        p.name as product_name,
        a.views,
        a.clicks,
        a.purchases,
        COALESCE(SUM(o.total_price), 0) as revenue,
        CASE 
          WHEN a.views > 0 THEN ROUND((a.purchases::numeric / a.views::numeric) * 100, 2)
          ELSE 0
        END as conversion_rate
       FROM products p
       LEFT JOIN analytics a ON p.id = a.product_id
       LEFT JOIN orders o ON p.id = o.product_id
       WHERE p.seller_id = $1
       GROUP BY p.id, p.name, a.views, a.clicks, a.purchases
       ORDER BY p.created_at DESC`,
      [seller_id]
    );

    res.json({
      data: analyticsResult.rows
    });
  } catch (error) {
    console.error('Error in GET /analytics:', error);
    res.status(500).json({
      error: 'DatabaseError',
      message: 'Failed to retrieve analytics'
    });
  }
});

export default router;
