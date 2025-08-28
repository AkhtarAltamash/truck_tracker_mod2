@echo off
echo ========================================
echo   Location Tracking Backend Server
echo ========================================
echo.

REM Check if Python is installed
python --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Python is not installed or not in PATH
    echo Please install Python 3.7 or higher
    pause
    exit /b 1
)

echo Python found. Starting server...
echo.

REM Change to the backend directory
cd /d "%~dp0"

REM Install dependencies if needed
echo Installing dependencies...
pip install -r requirements.txt

echo.
echo Starting Flask server on http://0.0.0.0:5000
echo Press Ctrl+C to stop the server
echo.

REM Start the Flask server
python app.py

pause
