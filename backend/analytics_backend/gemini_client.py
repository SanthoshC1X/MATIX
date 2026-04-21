import google.generativeai as genai
import os
from dotenv import load_dotenv
from tenacity import retry, stop_after_attempt, wait_exponential
import json

load_dotenv()

# Configure Gemini API
genai.configure(api_key=os.getenv("GEMINI_API_KEY"))
model = genai.GenerativeModel('gemini-pro')

@retry(
    stop=stop_after_attempt(3),
    wait=wait_exponential(multiplier=1, min=2, max=10),
    reraise=True
)
async def call_gemini_api(prompt: str, timeout: int = 10):
    """
    Call Gemini API with retry logic
    
    Args:
        prompt: The prompt to send to Gemini
        timeout: Timeout in seconds
        
    Returns:
        Response text from Gemini
        
    Raises:
        Exception: If all retry attempts fail
    """
    try:
        response = await model.generate_content_async(
            prompt,
            generation_config={
                'temperature': 0.7,
                'max_output_tokens': 1000,
            }
        )
        return response.text
    except Exception as e:
        print(f"❌ Gemini API call failed: {e}")
        raise

def parse_json_response(response_text: str):
    """
    Parse JSON from Gemini response
    Handles cases where response might have markdown code blocks
    """
    try:
        # Try direct JSON parse
        return json.loads(response_text)
    except json.JSONDecodeError:
        # Try to extract JSON from markdown code blocks
        if "```json" in response_text:
            start = response_text.find("```json") + 7
            end = response_text.find("```", start)
            json_str = response_text[start:end].strip()
            return json.loads(json_str)
        elif "```" in response_text:
            start = response_text.find("```") + 3
            end = response_text.find("```", start)
            json_str = response_text[start:end].strip()
            return json.loads(json_str)
        else:
            raise ValueError(f"Could not parse JSON from response: {response_text}")
