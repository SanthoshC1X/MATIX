from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from dotenv import load_dotenv
import os
import asyncio
from datetime import datetime

# Import database functions
from db import init_db_pool, close_db_pool

# Import AI agents
from agents.content_writer_agent import generate_caption_and_description
from agents.price_analytics_agent import suggest_pricing
from agents.keyword_agent import generate_keywords_and_hashtags
from agents.timing_agent import suggest_optimal_posting_time
from agents.chatbot_agent import generate_chatbot_response

load_dotenv()

app = FastAPI(
    title="AI Service",
    description="AI agents for marketplace content generation and chatbot",
    version="1.0.0"
)

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow all origins in development
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Request models
class GenerateContentRequest(BaseModel):
    name: str
    category: str
    base_description: str
    image_url: str

class ChatbotRequest(BaseModel):
    product_id: int
    message: str

@app.on_event("startup")
async def startup_event():
    """Initialize database connection pool on startup"""
    await init_db_pool()

@app.on_event("shutdown")
async def shutdown_event():
    """Close database connection pool on shutdown"""
    await close_db_pool()

@app.get("/")
def root():
    return {
        "status": "ok",
        "message": "AI Service Running",
        "version": "1.0.0"
    }

@app.get("/health")
def health_check():
    """Health check endpoint"""
    gemini_api_key = os.getenv("GEMINI_API_KEY")
    db_host = os.getenv("DB_HOST")
    
    return {
        "status": "healthy",
        "gemini_api_connected": bool(gemini_api_key),
        "database_connected": bool(db_host)
    }

@app.post("/generate-content")
async def generate_content(request: GenerateContentRequest):
    """
    Generate AI content using all agents in parallel
    Returns combined output from Content Writer, Price Analytics, Keyword, and Timing agents
    """
    try:
        # Execute all agents in parallel
        tasks = [
            generate_caption_and_description(request.name, request.category, request.base_description),
            suggest_pricing(request.name, request.category, request.base_description),
            generate_keywords_and_hashtags(request.name, request.category, request.base_description),
            suggest_optimal_posting_time(request.category)
        ]
        
        results = await asyncio.gather(*tasks, return_exceptions=True)
        
        # Combine results and handle failures
        output = {}
        errors = []
        agent_names = ["ContentWriter", "PriceAnalytics", "Keyword", "Timing"]
        
        for i, result in enumerate(results):
            if isinstance(result, Exception):
                errors.append({
                    'agent': agent_names[i],
                    'error': str(result)
                })
            else:
                output.update(result)
        
        # Add errors if any occurred
        if errors:
            output['errors'] = errors
        
        return output
        
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Content generation failed: {str(e)}")

@app.post("/chatbot")
async def chatbot(request: ChatbotRequest):
    """
    Generate chatbot response for product questions
    Returns AI-generated response with timestamp
    """
    try:
        result = await generate_chatbot_response(request.product_id, request.message)
        
        return {
            "response": result["response"],
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }
        
    except Exception as e:
        # Return fallback response on error
        return {
            "response": "I'm sorry, I'm having trouble processing your question right now. Please try again or contact the seller directly.",
            "timestamp": datetime.utcnow().isoformat() + "Z"
        }

if __name__ == "__main__":
    import uvicorn
    port = int(os.getenv("PORT", 8000))
    uvicorn.run(app, host="0.0.0.0", port=port)