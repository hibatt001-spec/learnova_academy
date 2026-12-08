import os
from dotenv import load_dotenv
from google import genai

load_dotenv()
client = genai.Client(api_key=os.environ["GEMINI_API_KEY"])

for m in ["gemini-3.5-flash-lite", "gemini-3.5-flash", "gemini-3.8-flash"]:
    try:
        rep = client.models.generate_content(model=m, contents="Dis bonjour en 3 mots")
        print(m, "-> OK :", rep.text.strip())
    except Exception as e:
        print(m, "-> ERREUR :", str(e)[:70])