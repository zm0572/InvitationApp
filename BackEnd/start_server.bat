@echo off
echo Starting FastAPI Backend Server...
echo.
echo Server will be accessible at:
echo - Swagger UI: http://localhost:8000/docs
echo - From Android Emulator: http://10.0.2.2:8000
echo - From Physical Device: http://YOUR_IP:8000
echo.
echo Press Ctrl+C to stop the server
echo.

cd src
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
