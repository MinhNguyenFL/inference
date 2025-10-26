# main.py
from fastapi import FastAPI

# Create the FastAPI application instance
app = FastAPI()

# Define the API endpoint (route) that will handle requests
@app.get("/")
def main():
    # This dictionary will be automatically converted to a JSON response
    return {"message": "Hello from inference!"}

# You do not need the 'if __name__ == "__main__":' block for running with a server like Uvicorn