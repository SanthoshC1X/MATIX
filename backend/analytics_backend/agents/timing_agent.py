from gemini_client import call_gemini_api, parse_json_response

async def suggest_optimal_posting_time(category: str):
    """
    Timing Agent
    Suggests optimal posting time based on category and e-commerce best practices
    
    Args:
        category: Product category
        
    Returns:
        dict: {day: str, time: str, timezone: str, reason: str}
    """
    prompt = f"""Based on e-commerce best practices, suggest the optimal day and time to post a {category} product for maximum visibility and sales.

Consider:
- Target audience behavior for {category} products
- Shopping patterns and peak times
- Social media engagement patterns
- Seasonal factors if relevant

Return ONLY a JSON object in this exact format:
{{
  "day": "Tuesday",
  "time": "10:00 AM",
  "timezone": "UTC",
  "reason": "Brief explanation of why this timing is optimal"
}}"""

    try:
        response_text = await call_gemini_api(prompt, timeout=5)
        result = parse_json_response(response_text)
        
        return {
            'day': result.get('day', 'Tuesday'),
            'time': result.get('time', '10:00 AM'),
            'timezone': result.get('timezone', 'UTC'),
            'reason': result.get('reason', 'Optimal timing based on general e-commerce patterns')
        }
    except Exception as e:
        print(f"❌ Timing Agent failed: {e}")
        raise