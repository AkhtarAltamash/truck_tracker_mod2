#!/usr/bin/env python3
"""
Startup script for the Location Tracking Backend
This script provides an easy way to start the Flask server with proper configuration
"""

import os
import sys
import subprocess
import time
import requests
from pathlib import Path

def check_python_version():
    """Check if Python version is compatible"""
    if sys.version_info < (3, 7):
        print("❌ Python 3.7 or higher is required")
        print(f"   Current version: {sys.version}")
        return False
    print(f"✅ Python version: {sys.version.split()[0]}")
    return True

def check_dependencies():
    """Check if required packages are installed"""
    required_packages = ['flask', 'flask_cors']
    missing_packages = []
    
    for package in required_packages:
        try:
            __import__(package.replace('-', '_'))
            print(f"✅ {package} is installed")
        except ImportError:
            missing_packages.append(package)
            print(f"❌ {package} is not installed")
    
    if missing_packages:
        print(f"\n📦 Installing missing packages: {', '.join(missing_packages)}")
        try:
            subprocess.check_call([sys.executable, '-m', 'pip', 'install', '-r', 'requirements.txt'])
            print("✅ Dependencies installed successfully")
        except subprocess.CalledProcessError:
            print("❌ Failed to install dependencies")
            return False
    
    return True

def start_server():
    """Start the Flask server"""
    print("\n🚀 Starting Location Tracking Backend Server...")
    
    # Get the directory of this script
    script_dir = Path(__file__).parent.absolute()
    app_path = script_dir / 'app.py'
    
    if not app_path.exists():
        print(f"❌ app.py not found at {app_path}")
        return False
    
    try:
        # Change to the backend directory
        os.chdir(script_dir)
        
        # Start the server
        print(f"   Working directory: {os.getcwd()}")
        print("   Server will start on: http://0.0.0.0:5000")
        print("   Press Ctrl+C to stop the server")
        print("-" * 50)
        
        # Start the Flask app
        subprocess.run([sys.executable, 'app.py'])
        
    except KeyboardInterrupt:
        print("\n\n🛑 Server stopped by user")
    except Exception as e:
        print(f"\n❌ Error starting server: {str(e)}")
        return False
    
    return True

def test_server():
    """Test if the server is responding"""
    print("\n🔍 Testing server connection...")
    
    try:
        response = requests.get("http://localhost:5000/health", timeout=5)
        if response.status_code == 200:
            data = response.json()
            print("✅ Server is running and responding")
            print(f"   Status: {data['message']}")
            print(f"   Devices: {data['data']['devices_count']}")
            print(f"   Total locations: {data['data']['total_locations']}")
            return True
        else:
            print(f"❌ Server responded with status code: {response.status_code}")
            return False
    except requests.exceptions.ConnectionError:
        print("❌ Cannot connect to server")
        return False
    except Exception as e:
        print(f"❌ Error testing server: {str(e)}")
        return False

def main():
    """Main function"""
    print("📍 Location Tracking Backend - Startup Script")
    print("=" * 50)
    
    # Check Python version
    if not check_python_version():
        sys.exit(1)
    
    # Check dependencies
    if not check_dependencies():
        print("\n❌ Please install dependencies manually:")
        print("   pip install -r requirements.txt")
        sys.exit(1)
    
    # Check if server is already running
    if test_server():
        print("\n⚠️  Server is already running!")
        response = input("   Do you want to restart it? (y/N): ").strip().lower()
        if response not in ['y', 'yes']:
            print("   Keeping existing server running")
            return
    
    # Start the server
    start_server()

if __name__ == "__main__":
    main()
