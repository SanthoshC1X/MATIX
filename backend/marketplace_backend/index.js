import express from "express";
import dotenv from 'dotenv';
import cors from 'cors';
import { initSchema } from './initSchema.js';
import { initializeFirebase } from './auth.js';
import marketplaceRoutes from './routes/marketplace.js';
import sellerRoutes from './routes/seller.js';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());

// Health check endpoint
app.get("/", (req, res) => {
  res.json({ 
    status: "ok", 
    message: "Marketplace Backend Running",
    timestamp: new Date().toISOString()
  });
});

// Routes
app.use('/api/marketplace', marketplaceRoutes);
app.use('/api/seller', sellerRoutes);

// Initialize database and start server
async function startServer() {
  try {
    // Initialize Firebase Admin SDK
    initializeFirebase();
    
    // Initialize database schema
    await initSchema();
    
    // Start server
    app.listen(PORT, () => {
      console.log(`🚀 Server running on port ${PORT}`);
      console.log(`📍 Environment: ${process.env.NODE_ENV || 'development'}`);
    });
  } catch (error) {
    console.error('❌ Failed to start server:', error.message);
    process.exit(1);
  }
}

startServer();