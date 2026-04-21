# Implementation Plan: Marketplace Backend System

## Overview

This implementation plan breaks down the marketplace backend system into sequential, executable tasks. The system consists of three main components:

1. **Database Schema**: PostgreSQL tables with auto-initialization
2. **Marketplace Backend**: Node.js Express server with 8 API endpoints
3. **AI Service**: FastAPI microservice with 5 AI agents powered by Gemini API

The implementation follows a bottom-up approach: database → backend core → AI service → integration → testing.

## Tasks

- [x] 1. Set up project structure and dependencies
  - Create directory structure for both services
  - Initialize Node.js project for Marketplace Backend with package.json
  - Initialize Python project for AI Service with requirements.txt
  - Install core dependencies: express, pg, firebase-admin, axios, cors, dotenv for Node.js
  - Install core dependencies: fastapi, uvicorn, google-generativeai, asyncpg, tenacity, pydantic for Python
  - Create .env.example files for both services
  - _Requirements: 14.1, 14.2, 14.3, 14.4_

- [x] 2. Implement database schema initialization
  - [x] 2.1 Create database connection module for Marketplace Backend
    - Write db.js with PostgreSQL connection pool configuration
    - Implement connection error handling and retry logic
    - Export pool instance for use across the application
    - _Requirements: 14.1, 8.6_
  
  - [x] 2.2 Create schema initialization script
    - Write SQL DDL statements for users table with indexes
    - Write SQL DDL statements for products table with indexes and foreign keys
    - Write SQL DDL statements for orders table with indexes and foreign keys
    - Write SQL DDL statements for analytics table with indexes and foreign keys
    - Write SQL DDL statements for chat_logs table with indexes and foreign keys
    - Implement initSchema() function that executes all CREATE TABLE IF NOT EXISTS statements
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5, 8.6_
  
  - [x] 2.3 Add schema initialization to server startup
    - Call initSchema() on Marketplace Backend startup
    - Log success/failure of schema creation
    - Exit with error if schema initialization fails
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5_

- [x] 3. Implement Firebase authentication integration
  - [x] 3.1 Set up Firebase Admin SDK
    - Initialize Firebase Admin with service account credentials from environment
    - Create auth.js middleware module
    - Implement verifyFirebaseToken() middleware function
    - Handle missing/invalid authorization headers with 401 responses
    - Extract user info (firebase_uid, email, display_name) from decoded token
    - _Requirements: 6.1, 6.4, 14.4_
  
  - [ ]* 3.2 Write unit tests for authentication middleware
    - Test valid token verification
    - Test expired token rejection
    - Test missing authorization header
    - Test malformed token format
    - _Requirements: 6.4_

- [x] 4. Implement seller connection endpoint
  - [x] 4.1 Create POST /connect endpoint
    - Apply verifyFirebaseToken middleware
    - Query database for existing user by firebase_uid
    - If user exists, return user profile
    - If user doesn't exist, insert new user record with email, display_name, firebase_uid
    - Return user profile with id, email, display_name, firebase_uid, created_at
    - Handle database errors with 500 responses
    - _Requirements: 6.1, 6.2, 6.3, 6.5_
  
  - [ ]* 4.2 Write integration tests for /connect endpoint
    - Test new user creation flow
    - Test existing user retrieval
    - Test unauthorized access without token
    - _Requirements: 6.1, 6.2, 6.3_

- [x] 5. Implement product listing and retrieval endpoints
  - [x] 5.1 Create GET /products endpoint
    - Query database for all products with status = 'published'
    - Return array of products with id, name, price, image_url, seller_id
    - Handle empty results with empty array
    - Handle database errors with 500 responses
    - _Requirements: 1.1, 1.4, 1.5_
  
  - [x] 5.2 Create GET /product/:id endpoint
    - Parse product id from URL parameters
    - Query database for product by id with JOIN to analytics table
    - If product not found, return 404 error
    - Increment views counter in analytics table atomically
    - Return complete product details including analytics (views, clicks, purchases)
    - _Requirements: 1.2, 1.3, 1.5, 12.1_
  
  - [ ]* 5.3 Write integration tests for product endpoints
    - Test /products returns only published products
    - Test /product/:id returns complete details
    - Test /product/:id with invalid id returns 404
    - Test views counter increments on each request
    - _Requirements: 1.1, 1.2, 1.3, 1.4_

- [x] 6. Implement product creation endpoint
  - [x] 6.1 Create POST /product/create endpoint
    - Apply verifyFirebaseToken middleware
    - Validate required fields: name, price, description, image_url
    - Validate image_url is valid HTTPS URL
    - Validate price is non-negative number
    - Insert product record with seller_id from authenticated user
    - Initialize analytics record with product_id and zero counters
    - Return created product with id, name, description, price, image_url, status, seller_id, created_at
    - Handle validation errors with 400 responses
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5, 9.3_
  
  - [ ]* 6.2 Write integration tests for product creation
    - Test successful product creation with valid data
    - Test validation errors for missing fields
    - Test validation errors for invalid image_url
    - Test analytics record initialization
    - Test unauthorized access without token
    - _Requirements: 5.1, 5.2, 5.4, 5.5_

- [x] 7. Checkpoint - Ensure database and authentication work correctly
  - Ensure all tests pass, ask the user if questions arise.

- [x] 8. Implement order creation endpoint
  - [x] 8.1 Create POST /order/create endpoint
    - Validate required fields: product_id, quantity, buyer_name, buyer_email, buyer_address
    - Validate buyer_email format
    - Validate quantity is positive integer
    - Query database to verify product exists and is published
    - Calculate total_price as product.price * quantity
    - Begin database transaction
    - Insert order record with all buyer details and total_price
    - Increment purchases counter in analytics table atomically
    - Commit transaction
    - Return order confirmation with order_id, total_price, product_name, confirmation_message
    - Handle validation errors with 400 responses
    - Handle product not found with 404 responses
    - Rollback transaction on errors
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 12.3_
  
  - [ ]* 8.2 Write integration tests for order creation
    - Test successful order creation with valid data
    - Test validation errors for missing fields
    - Test validation errors for invalid email format
    - Test product not found error
    - Test purchases counter increments
    - Test transaction rollback on failure
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5_

- [x] 9. Implement analytics retrieval endpoint
  - [x] 9.1 Create GET /analytics endpoint
    - Apply verifyFirebaseToken middleware
    - Query database for all products owned by authenticated seller
    - JOIN with analytics table to get views, clicks, purchases
    - JOIN with orders table to calculate revenue (SUM of total_price)
    - Calculate conversion_rate as (purchases / views) * 100
    - Return array of analytics objects with product_id, product_name, views, clicks, purchases, revenue, conversion_rate
    - Handle sellers with no products by returning empty array
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5_
  
  - [ ]* 9.2 Write integration tests for analytics endpoint
    - Test analytics retrieval for seller with multiple products
    - Test empty array for seller with no products
    - Test conversion_rate calculation
    - Test revenue calculation
    - Test unauthorized access without token
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5_

- [x] 10. Set up AI Service project structure
  - [x] 10.1 Create FastAPI application skeleton
    - Create main.py with FastAPI app initialization
    - Set up CORS middleware for cross-origin requests
    - Create /health endpoint returning service status
    - Load environment variables (GEMINI_API_KEY, database credentials)
    - _Requirements: 14.3, 10.5_
  
  - [x] 10.2 Create database connection module for AI Service
    - Write db.py with asyncpg connection pool
    - Implement init_db_pool() function for startup
    - Implement get_product_details() function to query product by id
    - Handle connection errors gracefully
    - _Requirements: 14.1_

- [x] 11. Implement AI agents
  - [x] 11.1 Create Gemini API client module
    - Initialize google.generativeai with API key from environment
    - Create gemini-pro model instance
    - Implement retry logic with tenacity (3 attempts, exponential backoff)
    - Implement call_gemini_api() function with timeout handling
    - _Requirements: 10.3, 14.3_
  
  - [x] 11.2 Implement Content Writer Agent
    - Create content_writer_agent.py module
    - Implement generate_caption_and_description() function
    - Build Gemini prompt with product name, category, base_description
    - Parse response to extract caption (max 100 chars) and description (max 500 chars)
    - Set timeout to 8 seconds
    - Return {caption: string, description: string}
    - _Requirements: 4.2_
  
  - [x] 11.3 Implement Price Analytics Agent
    - Create price_analytics_agent.py module
    - Implement suggest_pricing() function
    - Build Gemini prompt requesting JSON format price range
    - Parse response to extract min, max, recommended prices
    - Set timeout to 8 seconds
    - Return {min: number, max: number, recommended: number}
    - _Requirements: 4.3_
  
  - [x] 11.4 Implement Keyword Agent
    - Create keyword_agent.py module
    - Implement generate_keywords_and_hashtags() function
    - Build Gemini prompt requesting JSON format keywords and hashtags
    - Parse response to extract arrays of keywords and hashtags
    - Set timeout to 8 seconds
    - Return {keywords: string[], hashtags: string[]}
    - _Requirements: 4.4_
  
  - [x] 11.5 Implement Timing Agent
    - Create timing_agent.py module
    - Implement suggest_optimal_posting_time() function
    - Build Gemini prompt requesting JSON format day, time, timezone, reason
    - Parse response to extract timing recommendation
    - Set timeout to 5 seconds
    - Return {day: string, time: string, timezone: string, reason: string}
    - _Requirements: 4.5_
  
  - [x] 11.6 Implement Chatbot Agent
    - Create chatbot_agent.py module
    - Implement generate_chatbot_response() function
    - Query database for product details using product_id
    - Build Gemini prompt with product context and buyer message
    - Set timeout to 5 seconds
    - Return {response: string}
    - Handle product not found gracefully
    - _Requirements: 3.3, 3.4_

- [x] 12. Checkpoint - Ensure all AI agents work independently
  - Ensure all tests pass, ask the user if questions arise.

- [x] 13. Implement AI Service endpoints
  - [x] 13.1 Create POST /generate-content endpoint
    - Accept request body with name, category, base_description, image_url
    - Execute all agents in parallel using asyncio.gather with return_exceptions=True
    - Combine results from Content Writer, Price Analytics, Keyword, and Timing agents
    - Handle individual agent failures by collecting errors array
    - Return combined response with caption, description, price_suggestions, keywords, hashtags, optimal_posting_time, errors
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.7_
  
  - [x] 13.2 Create POST /chatbot endpoint
    - Accept request body with product_id and message
    - Call Chatbot Agent with product_id and message
    - Return {response: string, timestamp: ISO8601}
    - Handle Gemini API failures with fallback message
    - _Requirements: 3.3, 3.5_
  
  - [ ]* 13.3 Write integration tests for AI Service endpoints
    - Test /generate-content with all agents succeeding
    - Test /generate-content with one agent failing (partial results)
    - Test /chatbot with valid product_id
    - Test /chatbot with invalid product_id
    - Test timeout handling
    - _Requirements: 4.6, 4.7, 3.3, 3.5_

- [x] 14. Integrate Marketplace Backend with AI Service
  - [x] 14.1 Create POST /generate-ai endpoint in Marketplace Backend
    - Apply verifyFirebaseToken middleware
    - Validate required fields: name, category, base_description, image_url
    - Forward request to AI Service POST /generate-content using axios
    - Set timeout to 15 seconds
    - Implement retry logic (2 retries with 1 second delay)
    - Return AI Service response to client
    - Handle AI Service unavailable with 503 error
    - _Requirements: 4.1, 10.4_
  
  - [x] 14.2 Create POST /chatbot endpoint in Marketplace Backend
    - Validate required fields: product_id, message
    - Forward request to AI Service POST /chatbot using axios
    - Log conversation in chat_logs table with product_id, message, response, timestamp
    - Return {response: string, timestamp: ISO8601} to client
    - Handle AI Service unavailable with 503 error
    - _Requirements: 3.1, 3.2, 3.5_
  
  - [ ] 14.3 Write integration tests for AI integration
    - Test /generate-ai with successful AI Service response
    - Test /generate-ai with AI Service unavailable
    - Test /chatbot with successful response and logging
    - Test /chatbot with AI Service unavailable
    - _Requirements: 3.1, 3.2, 4.1_

- [x] 15. Implement error handling and logging
  - [x] 15.1 Add global error handler middleware to Marketplace Backend
    - Catch all unhandled errors
    - Log errors with timestamp, endpoint, error message, stack trace
    - Return consistent error format: {error: string, message: string}
    - Map error types to appropriate HTTP status codes
    - _Requirements: 13.2_
  
  - [x] 15.2 Add error logging to AI Service
    - Log Gemini API errors with agent name and error details
    - Log timeout errors with request context
    - Log database query errors
    - Use structured logging format with timestamp, level, service, error
    - _Requirements: 10.1, 10.2_
  
  - [x] 15.3 Implement CORS configuration
    - Enable CORS for all Marketplace Backend endpoints
    - Accept requests from any origin in development
    - Accept headers: Content-Type, Authorization
    - Accept methods: GET, POST, PUT, DELETE, OPTIONS
    - _Requirements: 15.1, 15.2, 15.3, 15.4_

- [x] 16. Add response format consistency
  - [x] 16.1 Create response helper functions
    - Implement successResponse(data) returning {data: ...}
    - Implement errorResponse(error, message, details) returning {error: ..., message: ..., details: ...}
    - Apply to all Marketplace Backend endpoints
    - _Requirements: 13.1, 13.2_
  
  - [x] 16.2 Standardize timestamp formats
    - Ensure all timestamps use ISO 8601 format
    - Convert database timestamps to ISO format in responses
    - _Requirements: 13.3_
  
  - [x] 16.3 Standardize numeric formats
    - Ensure price, quantity, counts returned as numbers not strings
    - Format decimal values to 2 decimal places for prices
    - _Requirements: 13.4_

- [x] 17. Implement analytics tracking
  - [x] 17.1 Add atomic increment functions
    - Create incrementViews(productId) function using UPDATE with atomic increment
    - Create incrementClicks(productId) function using UPDATE with atomic increment
    - Create incrementPurchases(productId) function using UPDATE with atomic increment
    - Update last_updated timestamp on each increment
    - _Requirements: 12.1, 12.2, 12.3, 12.4, 12.5_
  
  - [ ]* 17.2 Write concurrency tests for analytics
    - Test concurrent view increments maintain accurate count
    - Test concurrent purchase increments maintain accurate count
    - Test last_updated timestamp updates correctly
    - _Requirements: 12.5_

- [x] 18. Add environment validation
  - [x] 18.1 Create environment validation for Marketplace Backend
    - Check required variables: DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD, AI_SERVICE_URL, FIREBASE_PROJECT_ID
    - Log error and exit with non-zero status if any required variable is missing
    - Run validation on startup before initializing services
    - _Requirements: 14.1, 14.2, 14.4, 14.5_
  
  - [x] 18.2 Create environment validation for AI Service
    - Check required variables: GEMINI_API_KEY, DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD
    - Log error and exit with non-zero status if any required variable is missing
    - Run validation on startup before initializing services
    - _Requirements: 14.3, 14.1, 14.5_

- [x] 19. Final integration and testing
  - [x] 19.1 Test complete buyer flow
    - Start both services (Marketplace Backend and AI Service)
    - Test GET /products returns published products
    - Test GET /product/:id returns details and increments views
    - Test POST /chatbot generates AI response and logs conversation
    - Test POST /order/create creates order and increments purchases
    - _Requirements: 1.1, 1.2, 3.1, 2.1, 2.5_
  
  - [x] 19.2 Test complete seller flow
    - Test POST /connect creates/retrieves user with Firebase token
    - Test POST /product/create creates product and initializes analytics
    - Test POST /generate-ai returns content from all 5 agents
    - Test GET /analytics returns metrics for seller's products
    - _Requirements: 6.1, 5.1, 4.1, 7.1_
  
  - [ ]* 19.3 Write end-to-end integration tests
    - Test complete buyer journey from browse to purchase
    - Test complete seller journey from connect to analytics
    - Test error scenarios (AI Service down, database connection failure)
    - Test concurrent requests handling
    - _Requirements: 1.1, 2.1, 3.1, 4.1, 5.1, 6.1, 7.1_

- [x] 20. Final checkpoint - Verify system readiness
  - Ensure all tests pass, ask the user if questions arise.

## Notes

- Tasks marked with `*` are optional and can be skipped for faster MVP
- Each task references specific requirements for traceability
- The implementation follows a bottom-up approach: database → backend → AI service → integration
- Checkpoints ensure incremental validation at key milestones
- All database operations use connection pooling for performance
- All AI agent calls implement retry logic with exponential backoff
- Authentication is required only for seller operations, not buyer operations
- The system uses atomic increment operations for analytics to handle concurrent requests
