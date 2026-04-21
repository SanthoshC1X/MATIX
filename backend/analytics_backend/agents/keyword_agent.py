from gemini_client import call_gemini_api, parse_json_response

async def generate_keywords_and_hashtags(name: str, category: str, description: str):
    """
    Keyword Agent
    Generates SEO keywords and hashtags for product
    
    Args:
        name: Product name
        category: Product category
        description: Product description
        
    Returns:
        dict: {keywords: list[str], hashtags: list[str]}
    """
    prompt = f"""Generate 10 SEO keywords and 5 hashtags for a {category} product: '{name}'.

Description: {description}

Keywords should be:
- Relevant for search engines
- Mix of short and long-tail keywords
- Include category-specific terms
- Consider buyer intent

Hashtags should be:
- Social media friendly
- Popular and discoverable
- Mix of broad and niche tags
- No spaces, use camelCase or underscores

Return ONLY a JSON object in this exact format:
{{
  "keywords": ["keyword1", "keyword2", "keyword3", "keyword4", "keyword5", "keyword6", "keyword7", "keyword8", "keyword9", "keyword10"],
  "hashtags": ["#hashtag1", "#hashtag2", "#hashtag3", "#hashtag4", "#hashtag5"]
}}"""

    try:
        response_text = await call_gemini_api(prompt, timeout=8)
        result = parse_json_response(response_text)
        
        # Ensure we have arrays and clean them up
        keywords = result.get('keywords', [])[:10]  # Limit to 10
        hashtags = result.get('hashtags', [])[:5]   # Limit to 5
        
        # Clean hashtags (ensure they start with #)
        cleaned_hashtags = []
        for tag in hashtags:
            if not tag.startswith('#'):
                tag = '#' + tag
            cleaned_hashtags.append(tag)
        
        return {
            'keywords': keywords,
            'hashtags': cleaned_hashtags
        }
    except Exception as e:
        print(f"❌ Keyword Agent failed: {e}")
        raise