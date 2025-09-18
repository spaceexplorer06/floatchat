import os
from fastapi import FastAPI, HTTPException
from dotenv import load_dotenv
import requests
# Explicitly load the .env file from the same directory as main.py
load_dotenv(dotenv_path=os.path.join(os.path.dirname(__file__), '.env'))
from pydantic import BaseModel
from typing import Optional, Any, Dict, List

import chromadb
from sqlalchemy import create_engine, text
from sentence_transformers import SentenceTransformer
import google.generativeai as genai
from datetime import datetime

# --- Configuration ---
# Make sure to set your GOOGLE_API_KEY environment variable
# from google.colab import userdata
# GOOGLE_API_KEY=userdata.get('GOOGLE_API_KEY')
# genai.configure(api_key=GOOGLE_API_KEY)
GOOGLE_API_KEY = os.environ.get("GOOGLE_API_KEY")
if not GOOGLE_API_KEY:
    raise ValueError("No GOOGLE_API_KEY found in .env file")
genai.configure(api_key=GOOGLE_API_KEY)

# The DATABASE_URL is now loaded from the .env file
DB_URI = os.environ.get("DATABASE_URL")
if not DB_URI:
    raise ValueError("No DATABASE_URL found in .env file")

CHROMA_PATH = "./chroma_db"

# --- Pydantic Models for API ---
class ChatRequest(BaseModel):
    message: str

class ChartData(BaseModel):
    title: str
    x_axis_label: str
    y_axis_label: str
    spots: List[Dict[str, float]]

class ChatResponse(BaseModel):
    text: str
    chart_data: Optional[ChartData] = None

class ArgoFloatLocation(BaseModel):
    platform_number: str
    latitude: float
    longitude: float
    last_update: datetime

# --- Initialization ---
app = FastAPI()

# Initialize database and model connections
db_engine = create_engine(DB_URI)
chroma_client = chromadb.PersistentClient(path=CHROMA_PATH)
embedding_model = SentenceTransformer('all-MiniLM-L6-v2')
llm = genai.GenerativeModel('gemini-pro')

# --- RAG Pipeline Functions (Placeholders) ---

def retrieve_context_from_chroma(query: str) -> str:
    """
    Retrieve relevant context from ChromaDB based on the query.
    """
    collection = chroma_client.get_collection(name="argo_metadata")
    query_embedding = embedding_model.encode([query]).tolist()
    
    results = collection.query(
        query_embeddings=query_embedding,
        n_results=5
    )
    
    # Combine documents to form context
    context = "\n".join(results['documents'][0])
    print(f"Retrieved Context: {context}")
    return context

def generate_sql_query(user_query: str, context: str) -> str:
    """
    Use the LLM to generate a SQL query from the user's question and context.
    """
    prompt = f"""
    You are an expert PostgreSQL data analyst. Given the user's question and some context about the data, 
    write a SQL query to retrieve the necessary information from the 'argo_data' table.
    The table has columns: "platform_number", "time", "latitude", "longitude", "temperature", "salinity", "pressure".
    
    Context: {context}
    User Question: {user_query}
    
    SQL Query:
    """
    response = llm.generate_content(prompt)
    sql_query = response.text.strip().replace("```sql", "").replace("```", "")
    print(f"Generated SQL: {sql_query}")
    return sql_query

def execute_sql_query(sql_query: str) -> List[Dict[str, Any]]:
    """
    Execute the SQL query and return the results.
    """
    with db_engine.connect() as connection:
        result = connection.execute(text(sql_query))
        data = [row._asdict() for row in result]
        print(f"SQL Result Count: {len(data)}")
        return data

def generate_final_response(user_query: str, sql_results: List[Dict[str, Any]]) -> ChatResponse:
    """
    Use the LLM to generate a final, user-friendly response and chart data.
    """
    prompt = f"""
    You are a helpful ocean data assistant. Based on the user's question and the data retrieved from the database,
    formulate a friendly, insightful response. 
    
    If the data is suitable for a line chart (e.g., a time series), format it as a JSON object for the 'chart_data' field.
    The JSON should have: "title", "x_axis_label", "y_axis_label", and "spots" (a list of {"x": val, "y": val}).
    
    User Question: {user_query}
    Data: {sql_results[:10]}
    
    Respond in the format of a JSON object with "text" and optional "chart_data".
    """
    response = llm.generate_content(prompt)
    # This is a simplified parsing. A more robust solution would use a JSON-configured LLM or parse the text more carefully.
    cleaned_response = response.text.strip().replace("```json", "").replace("```", "")
    return ChatResponse.parse_raw(cleaned_response)

@app.post("/chat", response_model=ChatResponse)
async def chat_handler(request: ChatRequest):
    context = retrieve_context_from_chroma(request.message)
    sql_query = generate_sql_query(request.message, context)
    sql_results = execute_sql_query(sql_query)
    final_response = generate_final_response(request.message, sql_results)
    return final_response

@app.get("/floats", response_model=List[ArgoFloatLocation])
async def get_float_locations():
    """
    Fetches the last known location for each ARGO float in the database.
    """
    query = text("""
        SELECT DISTINCT ON (platform_number)
            platform_number, latitude, longitude, time as last_update
        FROM argo_data
        WHERE platform_number IS NOT NULL AND latitude IS NOT NULL AND longitude IS NOT NULL
        ORDER BY platform_number, time DESC;
    """)
    with db_engine.connect() as connection:
        result = connection.execute(query)
        return [row._asdict() for row in result]