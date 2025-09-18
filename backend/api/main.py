from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

app = FastAPI()

# Allow CORS for Flutter app
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

class Query(BaseModel):
    query: str

@app.post("/ask")
async def ask(query: Query):
    # TODO: Connect to your RAG pipeline here
    # For now, return a mock response
    return {
        "answer": f"Processing your query: '{query.query}'. "
                 "This is a mock response. In a real app, this would connect to your RAG system "
                 "and return actual ARGO float data analysis."
    }

@app.get("/")
async def root():
    return {"message": "ARGO Chatbot API is running!"}
