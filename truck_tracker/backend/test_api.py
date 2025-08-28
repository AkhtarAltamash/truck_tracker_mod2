#!/usr/bin/env python3
"""
Simple test script to verify Flask backend is working
Run this to test if your backend is accessible
"""

import requests
import socket
import time

def get_local_ip():
    """Get the local IP address of this computer"""
    try:
        # Connect to a remote address to determine local IP
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        local_ip = s.getsockname()[0]
        s.close()
        return local_ip
    except Exception:
        return "127.0.0.1"

def test_backend(url):
    """Test if backend is accessible"""
    try:
        print(f"🔍 Testing backend at: {url}")
        
        # Test health endpoint
        response = requests.get(f"{url}/health", timeout=5)
        print(f"✅ Health check: HTTP {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"📊 Server info: {data}")
            return True
        else:
            print(f"❌ Health check failed: {response.text}")
            return False
            
    except requests.exceptions.ConnectionError:
        print(f"❌ Connection failed: Cannot reach {url}")
        return False
    except requests.exceptions.Timeout:
        print(f"❌ Timeout: Backend not responding within 5 seconds")
        return False
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def main():
    print("🚀 Flask Backend Connection Test")
    print("=" * 40)
    
    # Get local IP
    local_ip = get_local_ip()
    print(f"📍 Your computer's local IP: {local_ip}")
    
    # Test different URLs
    test_urls = [
        f"http://{local_ip}:5000",
        "http://172.16.106.94:5000",
        "http://192.168.1.100:5000",
        "http://localhost:5000",
    ]
    
    print("\n🔧 Testing backend connections...")
    working_url = None
    
    for url in test_urls:
        if test_backend(url):
            working_url = url
            break
        print()
    
    if working_url:
        print(f"🎉 Backend is working at: {working_url}")
        print(f"📱 Use this URL in your Flutter app!")
    else:
        print("❌ No working backend found!")
        print("\n💡 Troubleshooting:")
        print("1. Make sure Flask backend is running")
        print("2. Check if port 5000 is not blocked by firewall")
        print("3. Try running: python app.py --host 0.0.0.0 --port 5000")
        print("4. Make sure both devices are on same WiFi network")

if __name__ == "__main__":
    main()
