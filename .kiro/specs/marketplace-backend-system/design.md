# Design Document: Marketplace Backend System

## Overview

The Marketplace Backend System is a dual-service architecture that powers two Flutter applications: a Marketplace App for buyers and an Analytics App for sellers. The system consists of:

1. **Marketplace_Backend**: A Node.js Express server that handles all marketplace operations, seller analytics, and acts as the primary API gateway
2. **AI_Service**: A FastAPI microservice providing five specialized AI agents powered by Google's Gemini API
3. **Database**: A PostgreSQL database with auto-schema creation for storing users, products, orders, analytics, and chat logs

### Key Design Decisions

- **Single Unified Backend**: One Node.js server handles both marketplace operations (`/api/marketplace/*`) and analytics operations (`/api/analytics/*`), simplifying deployment and reducing operational complexity
- **Microservice for AI**: Separate FastAPI service isolates AI operations, enabling independent scaling and Python-based AI library integration
- **Guest Checkout**: No authentication required for buyers, reducing friction in the purchase flow
- **Firebase Authentication**: Sellers authenticate via Google login through Firebase Auth, providing secure and familiar authentication
- **Cloudinary Integration**: Image storage handled by Flutter apps directly uploading to Cloudinary, reducing backend load
- **Auto-Schema Creation**: Database schema created programmatically on startup using SQL DDL statements, eliminating manual migration steps
- **Real-time Analytics**: Simple counter increments for views, clicks, and purchases without complex event streaming

## Architecture

### System Components

```mermaid
graph TB
    MA[Marketplace App<br/>Flutter - Buyers]
    AA[Analytics App<br/>Flutter - Sellers]
    MB[Marketplace Backend<br/>Node.js Express]
    AI[AI Service<br/>FastAPI]
    DB[(PostgreSQL<br/>Database)]
    FA[Firebase Auth]
    CL[Cloudinary]
    GM[Gemini API]
    
    MA -->|Browse Products<br/>Create Orders<br/>Chat| MB
    AA -->|Manage Products<br/>View Analytics<br/>Generate AI Content| MB
    AA -->|Upload Images| CL
    MB -->|Verify Tokens| FA
    MB -->|AI Requests| AI
    MB -->|CRUD Operations| DB
    AI -->|Product Data| DB
    AI -->|Generate Content| GM
    
    style MB fill:#4A90E2
    style AI fill:#7B68EE
    style DB fill:#50C878
    style FA fill:#FFA500
    style CL fill:#3448C5
    style GM fill:#DB4437
```

### Request Flow Patterns

**Buyer Flow (Guest Checkout)**
1. Marketplace App → GET /products → Marketplace Backend → Database → Return published products
2. Marketplace App → GET /product/:id → Marketplace Backend → Database (increment views) → Return product details
3. Marketplace App → POST /chatbot → Marketplace Backend → AI Service → Gemini API → Database (log chat) → Return response
4. Marketplace App → POST /order/create → Marketplace Backend → Database (create order, increment purchases) → Return confirmation

**Seller Flow (Authenticated)**
1. Analytics App → POST /connect → Marketplace Backend → Firebase Auth (verify token) → Database (create/retrieve user) → Return user profile
2. Analytics App → POST /generate-ai → Marketplace Backend → AI Service (all 5 agents) → Gemini API → Return AI-generated content
3. Analytics App → POST /product/create → Marketplace Backend → Firebase Auth (verify) → Database (create product + analytics) → Return product
4. Analytics App → GET /analytics → Marketplace Backend → Firebase Auth (verify) → Database (query seller's products + analytics) → Return metrics

### Technology Stack

**Marketplace Backend (Node.js)**
- Express.js for HTTP server
- pg (node-postgres) for PostgreSQL connection
- firebase-admin for token verification
- axios for HTTP requests to AI Service
- cors for cross-origin requests
- dotenv for environment configuration

**AI Service (FastAPI)**
- FastAPI for async HTTP server
- google-generativeai for Gemini API integration
- psycopg2 or asyncpg for PostgreSQL connection
- pydantic for request/response validation
- tenacity for retry logic

**Database**
- PostgreSQL 14+ with JSONB support
- Connection pooling for concurrent requests
- Atomic increment operations for analytics counters

## Components and Interfaces

### Marketplace Backend API Endpoints

#### Public Endpoints (No Authentication)

**GET /products**
- Returns: Array of published products
- Response: `{ data: [{ id, name, price, image_url, seller_id }] }`
- Status: 200 OK

**GET /product/:id**
- Parameters: `id` (integer, product ID)
- Returns: Complete product details with analytics
- Response: `{ data: { id, name, description, price, image_url, status, seller_id, created_at, updated_at, analytics: { views, clicks, purchases } } }`
- Status: 200 OK, 404 Not Found
- Side Effect: Increments views counter in analytics table

**POST /order/create**
- Body: `{ product_id, quantity, buyer_name, buyer_email, buyer_address }`
- Returns: Order confirmation
- Response: `{ data: { order_id, total_price, product_name, confirmation_message } }`
- Status: 200 OK, 400 Bad Request, 404 Not Found
- Side Effect: Creates order record, increments purchases counter

**POST /chatbot**
- Body: `{ product_id, message }`
- Returns: AI chatbot response
- Response: `{ data: { response, timestamp } }`
- Status: 200 OK, 400 Bad Request, 503 Service Unavailable
- Side Effect: Logs conversation in chat_logs table

#### Authenticated Endpoints (Require Firebase Token)

**POST /connect**
- Headers: `Authorization: Bearer <firebase_token>`
- Returns: User profile
- Response: `{ data: { id, email, display_name, firebase_uid, created_at } }`
- Status: 200 OK, 401 Unauthorized

**POST /product/create**
- Headers: `Authorization: Bearer <firebase_token>`
- Body: `{ name, description, price, image_url, status }`
- Returns: Created product
- Response: `{ data: { id, name, description, price, image_url, status, seller_id, created_at } }`
- Status: 200 OK, 400 Bad Request, 401 Unauthorized
- Side Effect: Creates product record, initializes analytics record

**POST /generate-ai**
- Headers: `Authorization: Bearer <firebase_token>`
- Body: `{ name, category, base_description, image_url }`
- Returns: AI-generated content from all agents
- Response: `{ data: { caption, description, price_suggestions: { min, max, recommended }, keywords: [], hashtags: [], optimal_posting_time } }`
- Status: 200 OK, 400 Bad Request, 401 Unauthorized, 503 Service Unavailable

**GET /analytics**
- Headers: `Authorization: Bearer <firebase_token>`
- Returns: Analytics for all seller's products
- Response: `{ data: [{ product_id, product_name, views, clicks, purchases, revenue, conversion_rate }] }`
- Status: 200 OK, 401 Unauthorized

### AI Service API Endpoints

**POST /chatbot**
- Body: `{ product_id, message }`
- Returns: Contextual AI response
- Response: `{ response, timestamp }`
- Internal: Queries database for product details, calls Gemini API

**POST /generate-content**
- Body: `{ name, category, base_description, image_url }`
- Returns: Combined output from all 5 AI agents
- Response: `{ caption, description, price_suggestions, keywords, hashtags, optimal_posting_time, errors: [] }`
- Internal: Invokes Content Writer, Price Analytics, Keyword, Timing agents in parallel

**GET /health**
- Returns: Service health status
- Response: `{ status: "healthy", gemini_api_connected: true, database_connected: true }`

### AI Agent Specifications

#### 1. Content Writer Agent
- **Purpose**: Generate compelling product captions and descriptions
- **Input**: `{ name, category, base_description, image_url }`
- **Gemini Prompt**: "Generate a compelling product caption (max 100 chars) and detailed description (max 500 chars) for a {category} product named '{name}'. Base info: {base_description}. Make it engaging and highlight key benefits."
- **Output**: `{ caption: string, description: string }`
- **Timeout**: 8 seconds

#### 2. Price Analytics Agent
- **Purpose**: Suggest optimal pricing based on category and market data
- **Input**: `{ name, category, base_description }`
- **Gemini Prompt**: "Analyze the market for {category} products similar to '{name}'. Suggest a price range (min, max, recommended) in USD. Consider: product features, target market, competition. Return JSON format: {min: number, max: number, recommended: number}"
- **Output**: `{ min: number, max: number, recommended: number }`
- **Timeout**: 8 seconds

#### 3. Keyword Agent
- **Purpose**: Generate SEO keywords and hashtags
- **Input**: `{ name, category, description }`
- **Gemini Prompt**: "Generate 10 SEO keywords and 5 hashtags for a {category} product: '{name}'. Description: {description}. Return JSON: {keywords: [string], hashtags: [string]}"
- **Output**: `{ keywords: string[], hashtags: string[] }`
- **Timeout**: 8 seconds

#### 4. Timing Agent
- **Purpose**: Suggest optimal posting time based on category
- **Input**: `{ category }`
- **Gemini Prompt**: "Based on e-commerce best practices, suggest the optimal day and time to post a {category} product for maximum visibility. Return JSON: {day: string, time: string, timezone: 'UTC', reason: string}"
- **Output**: `{ day: string, time: string, timezone: string, reason: string }`
- **Timeout**: 5 seconds

#### 5. Chatbot Agent
- **Purpose**: Answer buyer questions about products
- **Input**: `{ product_id, message, product_details: { name, description, price, category } }`
- **Gemini Prompt**: "You are a helpful shopping assistant. Answer this question about the product '{name}' (${price}): {message}. Product details: {description}. Be concise, friendly, and helpful. If you don't know, suggest contacting the seller."
- **Output**: `{ response: string }`
- **Timeout**: 5 seconds

## Data Models

### Database Schema

#### users table
```sql
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    firebase_uid VARCHAR(128) UNIQUE NOT NULL,
    email VARCHAR(255) NOT NULL,
    display_name VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_firebase_uid ON users(firebase_uid);
```

#### products table
```sql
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

CREATE INDEX idx_products_seller_id ON products(seller_id);
CREATE INDEX idx_products_status ON products(status);
```

#### orders table
```sql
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

CREATE INDEX idx_orders_product_id ON orders(product_id);
CREATE INDEX idx_orders_created_at ON orders(created_at);
```

#### analytics table
```sql
CREATE TABLE IF NOT EXISTS analytics (
    id SERIAL PRIMARY KEY,
    product_id INTEGER UNIQUE NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    views INTEGER DEFAULT 0 CHECK (views >= 0),
    clicks INTEGER DEFAULT 0 CHECK (clicks >= 0),
    purchases INTEGER DEFAULT 0 CHECK (purchases >= 0),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_analytics_product_id ON analytics(product_id);
```

#### chat_logs table
```sql
CREATE TABLE IF NOT EXISTS chat_logs (
    id SERIAL PRIMARY KEY,
    product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    message TEXT NOT NULL,
    response TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_chat_logs_product_id ON chat_logs(product_id);
CREATE INDEX idx_chat_logs_created_at ON chat_logs(created_at);
```

### Data Relationships

```mermaid
erDiagram
    users ||--o{ products : "sells"
    products ||--o{ orders : "ordered"
    products ||--|| analytics : "has"
    products ||--o{ chat_logs : "discussed"
    
    users {
        int id PK
        string firebase_uid UK
        string email
        string display_name
        timestamp created_at
    }
    
    products {
        int id PK
        int seller_id FK
        string name
        text description
        decimal price
        string image_url
        string status
        timestamp created_at
        timestamp updated_at
    }
    
    orders {
        int id PK
        int product_id FK
        int quantity
        string buyer_name
        string buyer_email
        text buyer_address
        decimal total_price
        timestamp created_at
    }
    
    analytics {
        int id PK
        int product_id FK
        int views
        int clicks
        int purchases
        timestamp last_updated
    }
    
    chat_logs {
        int id PK
        int product_id FK
        text message
        text response
        timestamp created_at
    }
```

### Data Validation Rules

**Product Validation**
- `name`: Required, 1-255 characters
- `description`: Optional, max 5000 characters
- `price`: Required, >= 0, max 2 decimal places
- `image_url`: Required, valid HTTPS URL
- `status`: Must be 'draft', 'published', or 'archived'

**Order Validation**
- `product_id`: Must exist and be published
- `quantity`: Required, integer > 0
- `buyer_name`: Required, 1-255 characters
- `buyer_email`: Required, valid email format
- `buyer_address`: Required, 1-5000 characters
- `total_price`: Calculated as `product.price * quantity`

**User Validation**
- `firebase_uid`: Required, unique, from Firebase Auth token
- `email`: Required, valid email format
- `display_name`: Optional, from Firebase Auth token

## Authentication Flow

### Firebase Authentication Integration

```mermaid
sequenceDiagram
    participant AA as Analytics App
    participant FA as Firebase Auth
    participant MB as Marketplace Backend
    participant DB as Database
    
    AA->>FA: Login with Google
    FA->>AA: Return ID Token
    AA->>MB: POST /connect<br/>Authorization: Bearer {token}
    MB->>FA: Verify Token
    FA->>MB: Token Valid + User Info
    MB->>DB: SELECT user WHERE firebase_uid = ?
    alt User Exists
        DB->>MB: Return user record
        MB->>AA: Return user profile
    else User Not Found
        MB->>DB: INSERT INTO users
        DB->>MB: Return new user record
        MB->>AA: Return user profile
    end
```

### Token Verification Process

**Implementation in Node.js**
```javascript
// Middleware for protected routes
async function verifyFirebaseToken(req, res, next) {
    const authHeader = req.headers.authorization;
    
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return res.status(401).json({
            error: 'Unauthorized',
            message: 'Missing or invalid authorization header'
        });
    }
    
    const token = authHeader.split('Bearer ')[1];
    
    try {
        const decodedToken = await admin.auth().verifyIdToken(token);
        req.user = {
            firebase_uid: decodedToken.uid,
            email: decodedToken.email,
            display_name: decodedToken.name
        };
        next();
    } catch (error) {
        return res.status(401).json({
            error: 'Unauthorized',
            message: 'Invalid or expired token'
        });
    }
}
```

### Protected Endpoints

All seller operations require authentication:
- POST /connect
- POST /product/create
- POST /generate-ai
- GET /analytics

Buyer operations are public (no authentication):
- GET /products
- GET /product/:id
- POST /order/create
- POST /chatbot

## Error Handling

### Error Response Format

All errors follow consistent JSON structure:
```json
{
    "error": "ErrorType",
    "message": "Human-readable error description",
    "details": {} // Optional additional context
}
```

### HTTP Status Codes

- **200 OK**: Successful request
- **400 Bad Request**: Invalid input, missing required fields
- **401 Unauthorized**: Missing, invalid, or expired authentication token
- **404 Not Found**: Resource (product, user) does not exist
- **500 Internal Server Error**: Unexpected server error
- **503 Service Unavailable**: AI Service or Gemini API unavailable

### Error Scenarios and Handling

#### Marketplace Backend Errors

**Database Connection Failure**
- Status: 500
- Response: `{ error: "DatabaseError", message: "Unable to connect to database" }`
- Action: Log error, return generic error to client, retry connection

**Product Not Found**
- Status: 404
- Response: `{ error: "NotFound", message: "Product with id {id} not found" }`
- Action: Return immediately, no retry

**Invalid Order Data**
- Status: 400
- Response: `{ error: "ValidationError", message: "Missing required fields", details: { missing: ["buyer_email", "quantity"] } }`
- Action: Return validation errors to client

**Firebase Token Verification Failure**
- Status: 401
- Response: `{ error: "Unauthorized", message: "Invalid or expired token" }`
- Action: Return immediately, client should re-authenticate

**AI Service Unavailable**
- Status: 503
- Response: `{ error: "ServiceUnavailable", message: "AI service is temporarily unavailable" }`
- Action: Log error, return to client, implement circuit breaker pattern

#### AI Service Errors

**Gemini API Failure**
- Response: `{ error: "GeminiAPIError", message: "Failed to generate content", agent: "ContentWriter" }`
- Action: Implement retry logic with exponential backoff (3 attempts)

**Gemini API Timeout**
- Response: `{ error: "Timeout", message: "Request timed out after 10 seconds" }`
- Action: Cancel request, return error to Marketplace Backend

**Database Query Failure (in AI Service)**
- Response: `{ error: "DatabaseError", message: "Unable to fetch product details" }`
- Action: Log error, return error to Marketplace Backend

**Partial Agent Failure**
- Response: `{ caption: "...", description: "...", errors: [{ agent: "PriceAnalytics", error: "Timeout" }] }`
- Action: Return successful agent results with error list for failed agents

### Retry Logic

#### Gemini API Retry Strategy

```python
from tenacity import retry, stop_after_attempt, wait_exponential

@retry(
    stop=stop_after_attempt(3),
    wait=wait_exponential(multiplier=1, min=2, max=10),
    reraise=True
)
async def call_gemini_api(prompt):
    # Attempt 1: immediate
    # Attempt 2: wait 2 seconds
    # Attempt 3: wait 4 seconds
    response = await gemini_client.generate_content(prompt)
    return response
```

#### Database Connection Retry

```javascript
// Node.js pg pool with automatic retry
const pool = new Pool({
    host: process.env.DB_HOST,
    port: process.env.DB_PORT,
    database: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    max: 20, // connection pool size
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 5000,
});

// Automatic retry on connection failure
pool.on('error', (err) => {
    console.error('Unexpected database error:', err);
    // Pool will automatically attempt to reconnect
});
```

#### AI Service Request Retry (from Marketplace Backend)

```javascript
async function callAIService(endpoint, data, retries = 2) {
    for (let attempt = 0; attempt <= retries; attempt++) {
        try {
            const response = await axios.post(
                `${AI_SERVICE_URL}${endpoint}`,
                data,
                { timeout: 15000 } // 15 second timeout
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
```

### Logging Strategy

**Marketplace Backend Logging**
- Request/response logging for all endpoints
- Error logging with stack traces
- Authentication failures
- Database query errors
- AI Service communication errors

**AI Service Logging**
- Gemini API request/response times
- Agent execution times
- Retry attempts and outcomes
- Database query performance
- Error details with context

**Log Format**
```json
{
    "timestamp": "2024-01-15T10:30:45.123Z",
    "level": "error",
    "service": "marketplace-backend",
    "endpoint": "/product/create",
    "error": "DatabaseError",
    "message": "Failed to insert product",
    "user_id": 123,
    "stack_trace": "..."
}
```

## Testing Strategy

### Unit Testing

**Marketplace Backend Unit Tests**
- Database query functions (CRUD operations)
- Input validation functions
- Token verification logic
- Analytics calculation functions (conversion rate, revenue)
- Error response formatting

**AI Service Unit Tests**
- Individual agent prompt generation
- Response parsing and validation
- Retry logic behavior
- Database query functions
- Health check endpoint

**Test Examples**
- Validate order creation with missing fields returns 400
- Validate product status transitions (draft → published → archived)
- Validate analytics counters increment atomically
- Validate Firebase token verification with expired token
- Validate AI agent timeout handling

### Integration Testing

**End-to-End Flows**
- Complete buyer flow: browse → view → chat → order
- Complete seller flow: connect → create product → generate AI content → view analytics
- AI Service integration: Marketplace Backend → AI Service → Gemini API
- Database integration: schema creation, foreign key constraints, cascade deletes

**Test Scenarios**
- Create order for published product, verify analytics increment
- Generate AI content with all agents succeeding
- Generate AI content with one agent failing (partial results)
- Authenticate seller, create product, verify ownership in analytics
- Concurrent order creation for same product (test atomic increments)

### API Testing

**Endpoint Testing**
- Test all endpoints with valid inputs
- Test all endpoints with invalid inputs (missing fields, wrong types)
- Test authentication on protected endpoints
- Test CORS headers
- Test response format consistency

**Load Testing Considerations**
- Database connection pool sizing (20 connections)
- AI Service concurrent request handling
- Gemini API rate limits
- Analytics counter performance under concurrent updates

### Property-Based Testing Assessment

This system is **NOT suitable for property-based testing** because:

1. **Infrastructure and External Services**: The system heavily relies on Firebase Auth, Gemini API, PostgreSQL, and Cloudinary - all external services whose behavior we don't control
2. **Side Effects**: Most operations have side effects (database writes, API calls, analytics increments) rather than pure input/output transformations
3. **CRUD Operations**: Core functionality is simple CRUD operations without complex transformation logic
4. **API Integration**: Testing focuses on correct integration between services rather than universal properties

**Appropriate Testing Approach**:
- **Unit tests** for validation logic, calculations, and error handling
- **Integration tests** for database operations and service communication
- **Mock-based tests** for external API interactions (Firebase, Gemini)
- **Example-based tests** for specific scenarios and edge cases

## Integration Patterns

### Marketplace Backend ↔ AI Service

**Communication Protocol**: HTTP/REST with JSON payloads

**Request Pattern**
```javascript
// Marketplace Backend calling AI Service
async function generateAIContent(productData) {
    try {
        const response = await axios.post(
            `${AI_SERVICE_URL}/generate-content`,
            {
                name: productData.name,
                category: productData.category,
                base_description: productData.base_description,
                image_url: productData.image_url
            },
            {
                timeout: 15000,
                headers: { 'Content-Type': 'application/json' }
            }
        );
        return response.data;
    } catch (error) {
        if (error.code === 'ECONNREFUSED') {
            throw new Error('AI Service unavailable');
        }
        throw error;
    }
}
```

**Response Handling**
- Success: Return AI-generated content to client
- Partial failure: Return successful agent results with error list
- Complete failure: Return 503 error to client

### AI Service ↔ Gemini API

**Communication Protocol**: Google AI SDK (google-generativeai)

**Agent Execution Pattern**
```python
import google.generativeai as genai
from tenacity import retry, stop_after_attempt, wait_exponential

genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
model = genai.GenerativeModel('gemini-pro')

@retry(stop=stop_after_attempt(3), wait=wait_exponential(multiplier=1, min=2, max=10))
async def execute_agent(agent_name, prompt):
    try:
        response = await model.generate_content_async(
            prompt,
            generation_config={
                'temperature': 0.7,
                'max_output_tokens': 1000,
            }
        )
        return parse_response(agent_name, response.text)
    except Exception as e:
        logger.error(f"Agent {agent_name} failed: {str(e)}")
        raise
```

**Parallel Agent Execution**
```python
import asyncio

async def generate_all_content(product_data):
    tasks = [
        execute_content_writer(product_data),
        execute_price_analytics(product_data),
        execute_keyword_agent(product_data),
        execute_timing_agent(product_data)
    ]
    
    results = await asyncio.gather(*tasks, return_exceptions=True)
    
    # Combine results, handling failures gracefully
    output = {}
    errors = []
    
    for i, result in enumerate(results):
        if isinstance(result, Exception):
            errors.append({'agent': agent_names[i], 'error': str(result)})
        else:
            output.update(result)
    
    if errors:
        output['errors'] = errors
    
    return output
```

### Marketplace Backend ↔ Database

**Connection Management**
```javascript
import pg from 'pg';
const { Pool } = pg;

const pool = new Pool({
    host: process.env.DB_HOST,
    port: process.env.DB_PORT,
    database: process.env.DB_NAME,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    max: 20,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 5000,
});

// Atomic increment for analytics
async function incrementAnalytics(productId, field) {
    const query = `
        UPDATE analytics 
        SET ${field} = ${field} + 1, 
            last_updated = CURRENT_TIMESTAMP 
        WHERE product_id = $1
    `;
    await pool.query(query, [productId]);
}
```

**Transaction Handling**
```javascript
// Create order with analytics update in transaction
async function createOrder(orderData) {
    const client = await pool.connect();
    try {
        await client.query('BEGIN');
        
        // Insert order
        const orderResult = await client.query(
            'INSERT INTO orders (product_id, quantity, buyer_name, buyer_email, buyer_address, total_price) VALUES ($1, $2, $3, $4, $5, $6) RETURNING id',
            [orderData.product_id, orderData.quantity, orderData.buyer_name, orderData.buyer_email, orderData.buyer_address, orderData.total_price]
        );
        
        // Increment purchases
        await client.query(
            'UPDATE analytics SET purchases = purchases + 1, last_updated = CURRENT_TIMESTAMP WHERE product_id = $1',
            [orderData.product_id]
        );
        
        await client.query('COMMIT');
        return orderResult.rows[0];
    } catch (error) {
        await client.query('ROLLBACK');
        throw error;
    } finally {
        client.release();
    }
}
```

### AI Service ↔ Database

**Connection Management**
```python
import asyncpg
import os

# Connection pool for async operations
pool = None

async def init_db_pool():
    global pool
    pool = await asyncpg.create_pool(
        host=os.getenv('DB_HOST'),
        port=int(os.getenv('DB_PORT', 5432)),
        database=os.getenv('DB_NAME'),
        user=os.getenv('DB_USER'),
        password=os.getenv('DB_PASSWORD'),
        min_size=5,
        max_size=20
    )

async def get_product_details(product_id):
    async with pool.acquire() as conn:
        row = await conn.fetchrow(
            'SELECT id, name, description, price FROM products WHERE id = $1',
            product_id
        )
        return dict(row) if row else None
```

### Analytics App ↔ Cloudinary

**Image Upload Flow**
```dart
// Flutter app directly uploads to Cloudinary
import 'package:cloudinary_sdk/cloudinary_sdk.dart';

Future<String> uploadProductImage(File imageFile) async {
  final cloudinary = Cloudinary.signedConfig(
    apiKey: cloudinaryApiKey,
    apiSecret: cloudinaryApiSecret,
    cloudName: cloudinaryCloudName,
  );
  
  final response = await cloudinary.upload(
    file: imageFile.path,
    folder: 'marketplace/products',
    resourceType: CloudinaryResourceType.image,
  );
  
  return response.secureUrl; // HTTPS URL to use in product creation
}
```

### Environment Configuration

**Marketplace Backend (.env)**
```
# Database
DB_HOST=localhost
DB_PORT=5432
DB_NAME=marketplace_db
DB_USER=postgres
DB_PASSWORD=your_password

# AI Service
AI_SERVICE_URL=http://localhost:8000

# Firebase
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY=your-private-key
FIREBASE_CLIENT_EMAIL=your-client-email

# Server
PORT=3000
NODE_ENV=development
```

**AI Service (.env)**
```
# Gemini API
GEMINI_API_KEY=your-gemini-api-key

# Database
DB_HOST=localhost
DB_PORT=5432
DB_NAME=marketplace_db
DB_USER=postgres
DB_PASSWORD=your_password

# Server
PORT=8000
```

### Deployment Architecture

```mermaid
graph TB
    subgraph "Production Environment"
        LB[Load Balancer]
        MB1[Marketplace Backend<br/>Instance 1]
        MB2[Marketplace Backend<br/>Instance 2]
        AI1[AI Service<br/>Instance 1]
        AI2[AI Service<br/>Instance 2]
        DB[(PostgreSQL<br/>Primary)]
        DBR[(PostgreSQL<br/>Replica)]
    end
    
    subgraph "External Services"
        FA[Firebase Auth]
        GM[Gemini API]
        CL[Cloudinary]
    end
    
    LB --> MB1
    LB --> MB2
    MB1 --> AI1
    MB1 --> AI2
    MB2 --> AI1
    MB2 --> AI2
    MB1 --> DB
    MB2 --> DB
    AI1 --> DBR
    AI2 --> DBR
    MB1 --> FA
    MB2 --> FA
    AI1 --> GM
    AI2 --> GM
    
    style LB fill:#FF6B6B
    style DB fill:#50C878
    style DBR fill:#50C878
