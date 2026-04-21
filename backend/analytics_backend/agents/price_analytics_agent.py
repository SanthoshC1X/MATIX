from gemini_client import call_gemini_api, parse_json_response

async def suggest_pricing(name: str, category: str, base_description: str):
    """
    Price Analytics Agent
    Suggests optimal pricing based on category and market data
    
    Args:
        name: Product name
        category: Product category
        base_description: Product description
        
    Returns:
        dict: {min: float, max: float, recommended: float}
    """
    prompt = f"""Analyze the market for {category} products similar to '{name}'. 

Product details: {base_description}

Suggest a price range (min, max, recommended) in USD. Consider:
- Product features and quality
- Target market segment
- Competition analysis
- Value proposition

Return ONLY a JSON object in this exact format:
{{
  "min": 10.99,
  "max": 49.99,
  "recommended": 29.99
}}

Make sure all values are numbers (not strings)."""

    try:
        response_text = await call_gemini_api(prompt, timeout=8)
        result = parse_json_response(response_text)
        
        # Ensure all values are floats and positive
        min_price = max(float(result.get('min', 0)), 0)
        max_price = max(float(result.get('max', 0)), min_price)
        recommended_price = max(float(result.get('recommended', 0)), min_price)
        recommended_price = min(recommended_price, max_price)
        
        return {
            'min': round(min_price, 2),
            'max': round(max_price, 2),
            'recommended': round(recommended_price, 2)
        }
    except Exception as e:
        print(f"❌ Price Analytics Agent failed: {e}")
        raise