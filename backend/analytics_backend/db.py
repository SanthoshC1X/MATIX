import asyncpg
import os
from dotenv import load_dotenv

load_dotenv()

# Global connection pool
pool = None

async def init_db_pool():
    """Initialize database connection pool"""
    global pool
    try:
        pool = await asyncpg.create_pool(
            host=os.getenv('DB_HOST', 'localhost'),
            port=int(os.getenv('DB_PORT', 5432)),
            database=os.getenv('DB_NAME', 'marketplace_db'),
            user=os.getenv('DB_USER', 'postgres'),
            password=os.getenv('DB_PASSWORD'),
            min_size=5,
            max_size=20
        )
        print("✅ Database connection pool initialized")
        return pool
    except Exception as e:
        print(f"❌ Failed to initialize database pool: {e}")
        raise

async def close_db_pool():
    """Close database connection pool"""
    global pool
    if pool:
        await pool.close()
        print("✅ Database connection pool closed")

async def get_product_details(product_id: int):
    """Get product details by ID"""
    global pool
    if not pool:
        raise Exception("Database pool not initialized")
    
    try:
        async with pool.acquire() as conn:
            row = await conn.fetchrow(
                'SELECT id, name, description, price FROM products WHERE id = $1',
                product_id
            )
            return dict(row) if row else None
    except Exception as e:
        print(f"❌ Error fetching product details: {e}")
        return None
