FROM python:3.11-slim

WORKDIR /app

# Copy requirements and install dependencies
COPY requirements-full.txt requirements.txt
RUN pip install --no-cache-dir -r requirements.txt

# Copy the entire application
COPY src/ ./src/
COPY .env .env

EXPOSE 8000

# Run the full application from src/main.py
CMD ["uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000"]
