from gemini_client import call_gemini_api
from db import get_product_details

async def generate_chatbot_response(product_id: int, message: str):
    """
    Chatbot Agent
    Generates contextual responses to buyer questions about products
    
    Args:
        product_id: ID of the product being asked about
        message: Buyer's question/message
        
    Returns:
        dict: {response: str}
    """
    try:
        # Get product details from database
        product_details = await get_product_details(product_id)
        
        if not product_details:
            return {
                'response': "I'm sorry, I couldn't find information about this product. Please contact the seller directly for more details."
            }
        
        name = product_details.get('name', 'this product')
        description = product_details.get('description', 'No description available')
        price = product_details.get('price', 'Price not available')
        
        prompt = f"""You are a helpful shopping assistant. Answer this question about the product '{name}' (${price}): {message}

Product details: {description}

Guidelines:
- Be concise, friendly, and helpful
- Focus on the specific question asked
- Use the product information provided
- If you don't know something specific, suggest contacting the seller
- Keep responses under 200 characters when possible
- Be encouraging about the purchase if appropriate

Respond naturally as a helpful assistant."""

        response_text = await call_gemini_api(prompt, timeout=5)
        
        return {
            'response': response_text.strip()
        }
    except Exception as e:
        print(f"❌ Chatbot Agent failed: {e}")
        # Return fallback response
        return {
            'response': "I'm sorry, I'm having trouble processing your question right now. Please try again or contact the seller directly."
        }