from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import HTMLResponse
from pydantic import BaseModel
import os
import re
from dotenv import load_dotenv
from openai import AzureOpenAI
import logging

# -----------------------------
# Load environment variables
# -----------------------------
load_dotenv()

AZURE_OPENAI_ENDPOINT = os.getenv("AZURE_OPENAI_ENDPOINT")
AZURE_OPENAI_KEY = os.getenv("AZURE_OPENAI_API_KEY") or os.getenv("AZURE_OPENAI_KEY")
AZURE_OPENAI_API_VERSION = os.getenv("AZURE_OPENAI_API_VERSION", "2025-01-01-preview")
AZURE_OPENAI_DEPLOYMENT = os.getenv("AZURE_OPENAI_DEPLOYMENT", "sarathi-deploy")

if not AZURE_OPENAI_ENDPOINT or not AZURE_OPENAI_KEY:
    raise RuntimeError("❌ Missing Azure OpenAI credentials. Check your `.env` file.")

# -----------------------------
# Azure OpenAI client
# -----------------------------
client = AzureOpenAI(
    api_version=AZURE_OPENAI_API_VERSION,
    azure_endpoint=AZURE_OPENAI_ENDPOINT,
    api_key=AZURE_OPENAI_KEY
)

# -----------------------------
# FastAPI setup
# -----------------------------
app = FastAPI()
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"]
)
app.mount("/static", StaticFiles(directory="static"), name="static")

# -----------------------------
# In-memory feed
# -----------------------------
feed_entries = []

# -----------------------------
# Request models
# -----------------------------
class ChatRequest(BaseModel):
    message: str

# -----------------------------
# Serve index.html
# -----------------------------
@app.get("/", response_class=HTMLResponse)
async def root():
    with open("static/index.html", "r", encoding="utf-8") as f:
        return f.read()

@app.get("/health")
async def health_check():
    return {
        "status": "ok",
        "env": {
            "endpoint": AZURE_OPENAI_ENDPOINT,
            "deployment": AZURE_OPENAI_DEPLOYMENT,
            "api_version": AZURE_OPENAI_API_VERSION,
        }
    }

# -----------------------------
# Feed context builder
# -----------------------------
STOPWORDS = {"the","and","for","with","this","that","have","from","your","you","are",
             "was","were","will","what","when","how","why","can","could","should",
             "about","on","in","to","of","it","is","as","at","by","or","an","a"}

def _clean_text(s: str) -> str:
    if not s:
        return ""
    return re.sub(r"\s+", " ", s).strip()

def build_feed_context(user_message: str, max_chars: int = 4000, k: int = 5) -> str:
    qwords = {w for w in re.findall(r"[A-Za-z0-9]{3,}", (user_message or "").lower()) if w not in STOPWORDS}
    scored = []
    for entry in reversed(feed_entries):
        text = _clean_text(entry.get("content", ""))[:2000]
        if not text:
            continue
        lw = text.lower()
        score = sum(lw.count(w) for w in qwords) + 0.1
        scored.append((score, entry.get("source", "unknown"), text))
    scored.sort(key=lambda x: x[0], reverse=True)
    chunks, total = [], 0
    for score, source, text in scored:
        snippet = text[:800]
        add = f"[Source: {source}] {snippet}"
        if total + len(add) > max_chars:
            break
        chunks.append(add)
        total += len(add)
        if len(chunks) >= k:
            break
    return "\n\n".join(chunks)

# -----------------------------
# Agent integration
# -----------------------------
from .services.agent import get_enhanced_response

# -----------------------------
# ChatGPT fallback
# -----------------------------
def generate_chatgpt_response(user_message: str, context: str) -> str:
    try:
        prompt = f"""
You are Sarathi AI, a friendly assistant for MyPursu services.
User asked: "{user_message}"
Use the following context if relevant:
{context}

Provide a concise, user-friendly answer.
"""
        response = client.chat.completions.create(
            model=AZURE_OPENAI_DEPLOYMENT,
            messages=[{"role": "user", "content": prompt}],
            temperature=0.5,
            max_tokens=300
        )
        return response.choices[0].message.content
    except Exception as e:
        logging.error(f"ChatGPT error: {e}")
        return "Oops! I couldn't generate a response. Please try again."

# -----------------------------
# Chat endpoint
# -----------------------------
@app.post("/chat")
async def chat_endpoint(request: ChatRequest):
    user_message = (request.message or "").strip()
    if not user_message:
        return {"response": "Please enter a message.", "intent": "none"}

    feed_context = build_feed_context(user_message)

    # Agent response
    reply_text, tool_calls, escalated, intent, metadata = get_enhanced_response(
        user_id="user_default",
        text=user_message,
        enabled_intents={"status", "appointment", "billing", "account", "faq"}
    )

    # Fallback to ChatGPT if needed
    if intent in {"faq", "chatgpt"} or escalated:
        combined_context = reply_text
        if feed_context:
            combined_context += f"\n\nReference knowledge:\n{feed_context}"
        final_reply = generate_chatgpt_response(user_message, combined_context)
    else:
        final_reply = reply_text

    return {
        "response": final_reply,
        "intent": intent,
        "tool_calls": tool_calls,
        "escalated": escalated,
        "metadata": metadata
    }
