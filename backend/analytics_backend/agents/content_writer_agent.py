from gemini_client import call_gemini_api

async def generate_caption_and_description(name: str, category: str, base_description: str):
    """
    Content Writer Agent
    Generates compelling product caption and description
    
    Args:
        name: Product name
        category: Product category
        base_description: Base product description
        
    Returns:
        dict: {caption: str, description: str}
    """
    prompt = f"""Generate a compelling product caption (max 100 chars) and detailed description (max 500 chars) for a {category} product named '{name}'. 

Base info: {base_description}

Make it engaging and highlight key benefits. Focus on what makes this product special and why customers should buy it.

Return ONLY a JSON object in this exact format:
{{
  "caption": "your caption here",
  "description": "your detailed description here"
}}"""

    try:
        response_text = await call_gemini_api(prompt, timeout=8)
        
        # Parse JSON response
        import json
        from gemini_client import parse_json_response
        
        result = parse_json_response(response_text)
        
        # Ensure caption and description are within limits
        caption = result.get('caption', '')[:100]
        description = result.get('description', '')[:500]
        
        return {
            'caption': caption,
            'description': description
        }
    except Exception as e:
        print(f"❌ Content Writer Agent failed: {e}")
        raise
