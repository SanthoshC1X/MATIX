import express from 'express';
import { pool } from '../db.js';
import axios from 'axios';

const router = express.Router();

/**
 * GET /products
 * Get all published products for marketplace listing
 */
router.get('/products', async (req, res) => {
  try {
    const result = await pool.query(
      `SELECT id, name, price, image_url, seller_id 
       FROM products 
       WHERE status = 'published' 
       ORDER BY created_at DESC`
    );

    res.json({
      data: result.rows
    });
  } catch (error) {
    console.error('Error in GET /products:', error);
    res.status(500).json({
      error: 'DatabaseError',
      message: 'Failed to retrieve products'
    });
  }
});

/**
 * GET /product/:id
 * Get detailed product information including analytics
 * Increments view counter
 */
router.get('/product/:id', async (req, res) => {
  const productId = parseInt(req.params.id);

  if (isNaN(productId)) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Invalid product ID'
    });
  }

  const client = await pool.connect();
  
  try {
    await client.query('BEGIN');

    // Get product details
    const productResult = await client.query(
      `SELECT p.id, p.name, p.description, p.price, p.image_url, p.status, 
              p.seller_id, p.created_at, p.updated_at
       FROM products p
       WHERE p.id = $1`,
      [productId]
    );

    if (productResult.rows.length === 0) {
      await client.query('ROLLBACK');
      return res.status(404).json({
        error: 'NotFound',
        message: `Product with id ${productId} not found`
      });
    }

    // Increment views counter atomically
    await client.query(
      `UPDATE analytics 
       SET views = views + 1, last_updated = CURRENT_TIMESTAMP 
       WHERE product_id = $1`,
      [productId]
    );

    // Get analytics data
    const analyticsResult = await client.query(
      `SELECT views, clicks, purchases 
       FROM analytics 
       WHERE product_id = $1`,
      [productId]
    );

    await client.query('COMMIT');

    const product = productResult.rows[0];
    const analytics = analyticsResult.rows[0] || { views: 0, clicks: 0, purchases: 0 };

    res.json({
      data: {
        ...product,
        analytics
      }
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('Error in GET /product/:id:', error);
    res.status(500).json({
      error: 'DatabaseError',
      message: 'Failed to retrieve product details'
    });
  } finally {
    client.release();
  }
});

/**
 * POST /chatbot
 * Handle chatbot questions about products
 * Forwards to AI Service and logs conversation
 */
router.post('/chatbot', async (req, res) => {
  const { product_id, message } = req.body;

  // Validate required fields
  const missingFields = [];
  if (!product_id) missingFields.push('product_id');
  if (!message) missingFields.push('message');

  if (missingFields.length > 0) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Missing required fields',
      details: { missing: missingFields }
    });
  }

  try {
    // Call AI Service chatbot
    const aiResponse = await axios.post(
      `${process.env.AI_SERVICE_URL}/chatbot`,
      {
        product_id: parseInt(product_id),
        message
      },
      { 
        timeout: 10000,
        headers: { 'Content-Type': 'application/json' }
      }
    );

    const { response, timestamp } = aiResponse.data;

    // Log conversation in database
    await pool.query(
      'INSERT INTO chat_logs (product_id, message, response) VALUES ($1, $2, $3)',
      [product_id, message, response]
    );

    res.json({
      data: {
        response,
        timestamp
      }
    });
  } catch (error) {
    console.error('Error in POST /chatbot:', error);
    
    if (error.code === 'ECONNREFUSED' || error.response?.status >= 500) {
      res.status(503).json({
        error: 'ServiceUnavailable',
        message: 'AI service is temporarily unavailable'
      });
    } else {
      res.status(500).json({
        error: 'InternalError',
        message: 'Failed to process chatbot request'
      });
    }
  }
});

/**
 * POST /order/create
 * Create a new order (guest checkout - no authentication required)
 * Increments purchase counter in analytics
 */
router.post('/order/create', async (req, res) => {
  const { product_id, quantity, buyer_name, buyer_email, buyer_address } = req.body;

  // Validate required fields
  const missingFields = [];
  if (!product_id) missingFields.push('product_id');
  if (!quantity) missingFields.push('quantity');
  if (!buyer_name) missingFields.push('buyer_name');
  if (!buyer_email) missingFields.push('buyer_email');
  if (!buyer_address) missingFields.push('buyer_address');

  if (missingFields.length > 0) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Missing required fields',
      details: { missing: missingFields }
    });
  }

  // Validate quantity
  const quantityNum = parseInt(quantity);
  if (isNaN(quantityNum) || quantityNum <= 0) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Quantity must be a positive integer'
    });
  }

  // Validate email format (basic)
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
  if (!emailRegex.test(buyer_email)) {
    return res.status(400).json({
      error: 'ValidationError',
      message: 'Invalid email format'
    });
  }

  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    // Verify product exists and is published
    const productResult = await client.query(
      'SELECT id, name, price, status FROM products WHERE id = $1',
      [product_id]
    );

    if (productResult.rows.length === 0) {
      await client.query('ROLLBACK');
      return res.status(404).json({
        error: 'NotFound',
        message: `Product with id ${product_id} not found`
      });
    }

    const product = productResult.rows[0];

    if (product.status !== 'published') {
      await client.query('ROLLBACK');
      return res.status(400).json({
        error: 'ValidationError',
        message: 'Product is not available for purchase'
      });
    }

    // Calculate total price
    const total_price = parseFloat(product.price) * quantityNum;

    // Create order
    const orderResult = await client.query(
      `INSERT INTO orders (product_id, quantity, buyer_name, buyer_email, buyer_address, total_price) 
       VALUES ($1, $2, $3, $4, $5, $6) 
       RETURNING id, product_id, quantity, buyer_name, buyer_email, buyer_address, total_price, created_at`,
      [product_id, quantityNum, buyer_name, buyer_email, buyer_address, total_price]
    );

    // Increment purchases counter
    await client.query(
      `UPDATE analytics 
       SET purchases = purchases + 1, last_updated = CURRENT_TIMESTAMP 
       WHERE product_id = $1`,
      [product_id]
    );

    await client.query('COMMIT');

    const order = orderResult.rows[0];

    res.json({
      data: {
        order_id: order.id,
        total_price: order.total_price,
        product_name: product.name,
        confirmation_message: `Order placed successfully! You will receive a confirmation email at ${buyer_email}`
      }
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error('Error in POST /order/create:', error);
    res.status(500).json({
      error: 'DatabaseError',
      message: 'Failed to create order'
    });
  } finally {
    client.release();
  }
});

export default router;
