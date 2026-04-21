import { pool } from './db.js';

/**
 * Initialize database schema
 * Creates all required tables if they don't exist
 */
export async function initSchema() {
  const client = await pool.connect();
  
  try {
    console.log('🔧 Initializing database schema...');

    // Create users table
    await client.query(`
      CREATE TABLE IF NOT EXISTS users (
        id SERIAL PRIMARY KEY,
        firebase_uid VARCHAR(128) UNIQUE NOT NULL,
        email VARCHAR(255) NOT NULL,
        display_name VARCHAR(255),
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_users_firebase_uid ON users(firebase_uid);
    `);
    console.log('✅ Users table created');

    // Create products table
    await client.query(`
      CREATE TABLE IF NOT EXISTS products (
        id SERIAL PRIMARY KEY,
        seller_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        name VARCHAR(255) NOT NULL,
        description TEXT,
        price DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
        image_url TEXT NOT NULL,
        status VARCHAR(20) DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'archived')),
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_products_seller_id ON products(seller_id);
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_products_status ON products(status);
    `);
    console.log('✅ Products table created');

    // Create orders table
    await client.query(`
      CREATE TABLE IF NOT EXISTS orders (
        id SERIAL PRIMARY KEY,
        product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE RESTRICT,
        quantity INTEGER NOT NULL CHECK (quantity > 0),
        buyer_name VARCHAR(255) NOT NULL,
        buyer_email VARCHAR(255) NOT NULL,
        buyer_address TEXT NOT NULL,
        total_price DECIMAL(10, 2) NOT NULL CHECK (total_price >= 0),
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_orders_product_id ON orders(product_id);
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_orders_created_at ON orders(created_at);
    `);
    console.log('✅ Orders table created');

    // Create analytics table
    await client.query(`
      CREATE TABLE IF NOT EXISTS analytics (
        id SERIAL PRIMARY KEY,
        product_id INTEGER UNIQUE NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        views INTEGER DEFAULT 0 CHECK (views >= 0),
        clicks INTEGER DEFAULT 0 CHECK (clicks >= 0),
        purchases INTEGER DEFAULT 0 CHECK (purchases >= 0),
        last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_analytics_product_id ON analytics(product_id);
    `);
    console.log('✅ Analytics table created');

    // Create chat_logs table
    await client.query(`
      CREATE TABLE IF NOT EXISTS chat_logs (
        id SERIAL PRIMARY KEY,
        product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
        message TEXT NOT NULL,
        response TEXT NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      );
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_chat_logs_product_id ON chat_logs(product_id);
    `);
    
    await client.query(`
      CREATE INDEX IF NOT EXISTS idx_chat_logs_created_at ON chat_logs(created_at);
    `);
    console.log('✅ Chat logs table created');

    console.log('✅ Database schema initialization complete');
    return true;
  } catch (error) {
    console.error('❌ Database schema initialization failed:', error.message);
    throw error;
  } finally {
    client.release();
  }
}

export default initSchema;
