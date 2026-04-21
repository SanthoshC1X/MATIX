# Requirements Document

## Introduction

This document specifies the requirements for a dual-app marketplace backend system that serves two Flutter applications: a Marketplace App for buyers and an Analytics App for sellers. The system consists of a Node.js backend for data operations, a FastAPI microservice for AI agents powered by Gemini API, and a PostgreSQL database. The system enables guest checkout for buyers, authenticated seller operations, AI-powered content generation, and product analytics.

## Glossary

- **Marketplace_Backend**: Node.js Express server handling buyer-facing marketplace operations and seller analytics
- **AI_Service**: FastAPI microservice providing AI agent capabilities via Gemini API
- **Database**: PostgreSQL database storing users, products, orders, analytics, and chat logs
- **Marketplace_App**: Flutter application used by buyers to browse and purchase products
- **Analytics_App**: Flutter application used by sellers to manage products and view analytics
- **Buyer**: Guest user browsing and purchasing products (no authentication required)
- **Seller**: Authenticated user managing products and viewing analytics (Firebase Auth with Google login)
- **Product**: Item listed for sale with status (draft, published, archived)
- **Order**: Purchase transaction created by a buyer via guest checkout
- **AI_Agent**: Specialized AI component providing specific functionality (content writing, pricing, keywords, timing, chatbot)
- **Gemini_API**: Google's AI API used by AI agents for content generation and analysis
- **Firebase_Auth**: Authentication service for seller login via Google
- **Cloudinary**: Cloud storage service for product images
- **Guest_Checkout**: Order creation without user authentication

## Requirements

### Requirement 1: Product Listing and Retrieval

**User Story:** As a buyer, I want to browse all available products and view detailed product information, so that I can make informed purchase decisions.

#### Acceptance Criteria

1. WHEN a GET request is made to /products, THE Marketplace_Backend SHALL return a list of all published products with id, name, price, image_url, and seller_id
2. WHEN a GET request is made to /product/:id with a valid product id, THE Marketplace_Backend SHALL return complete product details including description, status, created_at, and analytics data
3. WHEN a GET request is made to /product/:id with an invalid product id, THE Marketplace_Backend SHALL return a 404 error with a descriptive message
4. THE Marketplace_Backend SHALL only return products with status "published" in the /products endpoint
5. FOR ALL valid product objects retrieved from the Database, the product data SHALL contain all required fields (id, name, price, seller_id, status)

### Requirement 2: Guest Order Creation

**User Story:** As a buyer, I want to create orders without creating an account, so that I can quickly complete purchases.

#### Acceptance Criteria

1. WHEN a POST request is made to /order/create with valid order data (product_id, quantity, buyer_name, buyer_email, buyer_address), THE Marketplace_Backend SHALL create an order record in the Database
2. WHEN a POST request is made to /order/create with missing required fields, THE Marketplace_Backend SHALL return a 400 error with a list of missing fields
3. WHEN an order is successfully created, THE Marketplace_Backend SHALL return the order id and confirmation details
4. THE Marketplace_Backend SHALL validate that the product_id exists and is published before creating an order
5. WHEN an order is created, THE Marketplace_Backend SHALL increment the purchase count in the analytics table for that product

### Requirement 3: AI Chatbot for Product Questions

**User Story:** As a buyer, I want to ask questions about products to an AI chatbot, so that I can get instant answers without contacting the seller.

#### Acceptance Criteria

1. WHEN a POST request is made to /chatbot with a message and product_id, THE Marketplace_Backend SHALL forward the request to the AI_Service chatbot agent
2. WHEN the AI_Service returns a chatbot response, THE Marketplace_Backend SHALL log the conversation in the chat_logs table with product_id, message, response, and timestamp
3. WHEN the AI_Service chatbot agent receives a request, THE AI_Service SHALL query the Database for product details and use Gemini_API to generate a contextual response
4. THE AI_Service SHALL return responses within 5 seconds for 95% of chatbot requests
5. IF the Gemini_API fails or times out, THEN THE AI_Service SHALL return a fallback message indicating the service is temporarily unavailable

### Requirement 4: AI Content Generation for Products

**User Story:** As a seller, I want to generate AI-powered content for my products, so that I can create compelling product listings efficiently.

#### Acceptance Criteria

1. WHEN a POST request is made to /generate-ai with product_data (name, category, base_description, image_url), THE Marketplace_Backend SHALL forward the request to the AI_Service
2. THE AI_Service SHALL invoke the Content_Writer_Agent to generate caption and description using Gemini_API
3. THE AI_Service SHALL invoke the Price_Analytics_Agent to generate price suggestions based on category and market data
4. THE AI_Service SHALL invoke the Keyword_Agent to generate hashtags and SEO keywords using Gemini_API
5. THE AI_Service SHALL invoke the Timing_Agent to suggest optimal posting times based on category and historical data
6. WHEN all AI agents complete processing, THE AI_Service SHALL return a combined response with caption, description, price_suggestions, keywords, hashtags, and optimal_posting_time
7. IF any AI agent fails, THEN THE AI_Service SHALL return partial results with an error field indicating which agents failed

### Requirement 5: Product Creation and Publishing

**User Story:** As a seller, I want to create and publish products to the marketplace, so that buyers can discover and purchase my items.

#### Acceptance Criteria

1. WHEN a POST request is made to /product/create with valid product data and Firebase_Auth token, THE Marketplace_Backend SHALL verify the seller's authentication
2. WHEN authentication is valid, THE Marketplace_Backend SHALL create a product record in the Database with status "draft" and the authenticated seller_id
3. WHEN a product is created with status "published", THE Marketplace_Backend SHALL make it visible in the /products endpoint
4. THE Marketplace_Backend SHALL validate that required fields (name, price, description, image_url) are present before creating a product
5. WHEN a product is created, THE Marketplace_Backend SHALL initialize an analytics record with zero views, clicks, and purchases

### Requirement 6: Seller Connection and Authentication

**User Story:** As a seller, I want to connect to the marketplace using my Google account, so that I can securely manage my products.

#### Acceptance Criteria

1. WHEN a POST request is made to /connect with a Firebase_Auth token, THE Marketplace_Backend SHALL verify the token with Firebase_Auth
2. WHEN the token is valid and the user does not exist in the Database, THE Marketplace_Backend SHALL create a new user record with email, display_name, and firebase_uid
3. WHEN the token is valid and the user exists, THE Marketplace_Backend SHALL return the existing user profile
4. WHEN the token is invalid or expired, THE Marketplace_Backend SHALL return a 401 error
5. THE Marketplace_Backend SHALL only allow authenticated sellers to access /product/create, /generate-ai, and /analytics endpoints

### Requirement 7: Product Analytics Retrieval

**User Story:** As a seller, I want to view performance metrics for my products, so that I can understand which products are successful.

#### Acceptance Criteria

1. WHEN a GET request is made to /analytics with a Firebase_Auth token, THE Marketplace_Backend SHALL return analytics for all products owned by the authenticated seller
2. THE Marketplace_Backend SHALL return metrics including product_id, product_name, views, clicks, purchases, revenue, and conversion_rate
3. WHEN a seller has no products, THE Marketplace_Backend SHALL return an empty array
4. THE Marketplace_Backend SHALL calculate conversion_rate as (purchases / views) * 100
5. THE Marketplace_Backend SHALL calculate revenue as sum of (order quantity * product price) for each product

### Requirement 8: Database Schema and Initialization

**User Story:** As a system administrator, I want the database schema to be automatically created from code, so that deployment is simplified.

#### Acceptance Criteria

1. WHEN the Marketplace_Backend starts, THE Database SHALL create the users table if it does not exist with fields: id, firebase_uid, email, display_name, created_at
2. WHEN the Marketplace_Backend starts, THE Database SHALL create the products table if it does not exist with fields: id, seller_id, name, description, price, image_url, status, created_at, updated_at
3. WHEN the Marketplace_Backend starts, THE Database SHALL create the orders table if it does not exist with fields: id, product_id, quantity, buyer_name, buyer_email, buyer_address, total_price, created_at
4. WHEN the Marketplace_Backend starts, THE Database SHALL create the analytics table if it does not exist with fields: id, product_id, views, clicks, purchases, last_updated
5. WHEN the Marketplace_Backend starts, THE Database SHALL create the chat_logs table if it does not exist with fields: id, product_id, message, response, created_at
6. THE Database SHALL enforce foreign key constraints: products.seller_id references users.id, orders.product_id references products.id, analytics.product_id references products.id

### Requirement 9: Image Upload and Storage

**User Story:** As a seller, I want to upload product images from the Analytics App, so that my products have visual representation.

#### Acceptance Criteria

1. WHEN the Analytics_App uploads an image to Cloudinary, THE Analytics_App SHALL receive a public image URL
2. WHEN creating a product, THE Marketplace_Backend SHALL accept the Cloudinary image URL in the image_url field
3. THE Marketplace_Backend SHALL validate that image_url is a valid HTTPS URL before storing in the Database
4. WHEN a product is retrieved, THE Marketplace_Backend SHALL return the image_url for display in the Marketplace_App
5. THE Marketplace_Backend SHALL not store image binary data in the Database

### Requirement 10: AI Service Health and Error Handling

**User Story:** As a system administrator, I want the AI service to handle errors gracefully, so that the system remains stable when Gemini API fails.

#### Acceptance Criteria

1. WHEN the Gemini_API returns an error, THE AI_Service SHALL log the error with timestamp, agent_name, and error_message
2. WHEN the Gemini_API times out after 10 seconds, THE AI_Service SHALL return an error response to the Marketplace_Backend
3. THE AI_Service SHALL implement retry logic with exponential backoff for Gemini_API failures (max 3 retries)
4. WHEN the AI_Service is unreachable, THE Marketplace_Backend SHALL return a 503 error to the client with a descriptive message
5. THE AI_Service SHALL expose a /health endpoint that returns service status and Gemini_API connectivity

### Requirement 11: Product Status Management

**User Story:** As a seller, I want to manage product status (draft, published, archived), so that I can control product visibility.

#### Acceptance Criteria

1. WHEN a product is created, THE Marketplace_Backend SHALL set the default status to "draft"
2. WHEN a seller updates product status to "published", THE Marketplace_Backend SHALL make the product visible in the /products endpoint
3. WHEN a seller updates product status to "archived", THE Marketplace_Backend SHALL remove the product from the /products endpoint but retain it in the Database
4. THE Marketplace_Backend SHALL only allow status transitions: draft → published, published → archived, archived → published
5. WHEN a product status is updated, THE Marketplace_Backend SHALL update the updated_at timestamp

### Requirement 12: Analytics Tracking

**User Story:** As a system administrator, I want to track product views and clicks, so that sellers can see engagement metrics.

#### Acceptance Criteria

1. WHEN a product is viewed in the Marketplace_App (GET /product/:id), THE Marketplace_Backend SHALL increment the views count in the analytics table
2. WHEN a product link is clicked in the Marketplace_App, THE Marketplace_App SHALL send a tracking event to increment the clicks count
3. WHEN an order is created for a product, THE Marketplace_Backend SHALL increment the purchases count in the analytics table
4. THE Marketplace_Backend SHALL update the last_updated timestamp in the analytics table whenever any metric changes
5. THE analytics table SHALL maintain accurate counts even under concurrent requests (using atomic increment operations)

### Requirement 13: API Response Format Consistency

**User Story:** As a frontend developer, I want consistent API response formats, so that I can reliably parse responses in the Flutter apps.

#### Acceptance Criteria

1. THE Marketplace_Backend SHALL return successful responses with status code 200 and JSON body containing a "data" field
2. THE Marketplace_Backend SHALL return error responses with appropriate status codes (400, 401, 404, 500, 503) and JSON body containing "error" and "message" fields
3. THE Marketplace_Backend SHALL return timestamps in ISO 8601 format (YYYY-MM-DDTHH:mm:ss.sssZ)
4. THE Marketplace_Backend SHALL return numeric values (price, quantity, counts) as numbers, not strings
5. THE AI_Service SHALL return responses in JSON format matching the Marketplace_Backend's data structure

### Requirement 14: Environment Configuration

**User Story:** As a system administrator, I want to configure the system via environment variables, so that I can deploy to different environments without code changes.

#### Acceptance Criteria

1. THE Marketplace_Backend SHALL read database connection parameters from environment variables: DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD
2. THE Marketplace_Backend SHALL read the AI_Service URL from environment variable: AI_SERVICE_URL
3. THE AI_Service SHALL read the Gemini API key from environment variable: GEMINI_API_KEY
4. THE Marketplace_Backend SHALL read the Firebase project configuration from environment variable: FIREBASE_CONFIG
5. IF any required environment variable is missing at startup, THEN THE system SHALL log an error and exit with a non-zero status code

### Requirement 15: CORS Configuration for Flutter Apps

**User Story:** As a frontend developer, I want the backend to accept requests from the Flutter apps, so that the apps can communicate with the backend.

#### Acceptance Criteria

1. THE Marketplace_Backend SHALL enable CORS for all endpoints
2. THE Marketplace_Backend SHALL accept requests from any origin during development
3. THE Marketplace_Backend SHALL accept requests with headers: Content-Type, Authorization
4. THE Marketplace_Backend SHALL accept HTTP methods: GET, POST, PUT, DELETE, OPTIONS
5. WHERE production deployment is configured, THE Marketplace_Backend SHALL restrict CORS to specific Flutter app origins
