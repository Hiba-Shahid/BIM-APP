#!/bin/bash

# Backend Development Server Runner
# This script activates the virtual environment and runs the FastAPI server

echo "🚀 Starting BIM App Backend Server..."
echo "📁 Working directory: $(pwd)"

# Check if venv exists
if [ ! -d "venv" ]; then
    echo "❌ Virtual environment not found! Creating one..."
    python3 -m venv venv
    echo "✅ Virtual environment created"
fi

# Activate virtual environment
echo "🔧 Activating virtual environment..."
source venv/bin/activate

# Check if activation worked
if [[ "$VIRTUAL_ENV" == "" ]]; then
    echo "❌ Failed to activate virtual environment"
    exit 1
fi

echo "✅ Virtual environment activated: $VIRTUAL_ENV"

# Check if FastAPI is installed
if ! python -c "import fastapi" 2>/dev/null; then
    echo "📦 Installing dependencies..."
    pip install -r requirements.txt
else
    echo "✅ Dependencies already installed"
fi

# Verify uvicorn is available
if ! which uvicorn >/dev/null 2>&1; then
    echo "❌ uvicorn not found in virtual environment"
    echo "📦 Installing uvicorn..."
    pip install uvicorn[standard]
fi

echo "🌐 Starting server on http://127.0.0.1:8000"
echo "📖 API docs available at http://127.0.0.1:8000/docs"
echo "🔄 Hot reload enabled (--reload)"
echo "Press Ctrl+C to stop the server"
echo ""

# Run the server with hot reload
uvicorn main:app --reload --host 0.0.0.0 --port 8000