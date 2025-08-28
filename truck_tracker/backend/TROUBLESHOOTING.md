# Network Connectivity Troubleshooting Guide

This guide helps resolve common network connectivity issues between your Flutter app and Flask backend.

## 🚨 **Common Issues & Solutions**

### **1. "Cannot connect to server" Error**

#### **Problem**: App shows "Backend disconnected" or connection fails

#### **Solutions**:

**A. Check if Flask server is running**
```bash
# In your backend directory
python app.py
```
- Look for: "Server will run on host=0.0.0.0, port=5000"
- Look for: "Local IP: [your-ip-address]"

**B. Verify server is accessible from computer**
```bash
# Test locally on the computer running Flask
curl http://localhost:5000/health
```
- Should return JSON response with status "success"

**C. Check Windows Firewall**
1. Open Windows Defender Firewall
2. Click "Allow an app or feature through Windows Defender Firewall"
3. Find "Python" or "python.exe"
4. Make sure it's allowed on both Private and Public networks
5. If not listed, click "Allow another app" and browse to your Python executable

**D. Check network configuration**
```bash
# In your backend directory
python app.py
```
- Note the "Local IP" shown (e.g., 192.168.1.100)
- Use this IP in your Flutter app: `http://192.168.1.100:5000`

### **2. "Connection timeout" Error**

#### **Problem**: App shows timeout errors when trying to connect

#### **Solutions**:

**A. Check network connectivity**
- Ensure both devices are on the same WiFi network
- Try pinging the computer from your phone (if possible)
- Check if other devices can access the computer

**B. Verify IP address**
```bash
# On Windows, open Command Prompt
ipconfig
```
- Look for "IPv4 Address" under your WiFi adapter
- Use this exact IP address

**C. Test with different ports**
If port 5000 is blocked, try a different port:
```python
# In app.py, change the port
app.run(host='0.0.0.0', port=8080, debug=False)
```
Then use: `http://192.168.1.100:8080`

### **3. "CORS Error" in Browser Console**

#### **Problem**: Browser shows CORS-related errors

#### **Solutions**:

**A. Verify CORS is properly configured**
The Flask app already has CORS enabled, but if you see CORS errors:
```python
# In app.py, ensure this is present
from flask_cors import CORS
CORS(app, resources={r"/*": {"origins": "*"}})
```

**B. Check if using correct URL**
- Use `http://` not `https://` for local development
- Ensure no trailing slash: `http://192.168.1.100:5000` (not `http://192.168.1.100:5000/`)

### **4. "Invalid URL" Error**

#### **Problem**: App shows "Invalid URL" when trying to connect

#### **Solutions**:

**A. Check URL format**
- Must start with `http://` or `https://`
- No spaces or special characters
- Example: `http://192.168.1.100:5000`

**B. Verify IP address format**
- Use IPv4 format: `192.168.1.100`
- Not IPv6: `::1` or `fe80::...`
- Not localhost: `localhost` (use actual IP)

## 🔧 **Step-by-Step Testing Process**

### **Step 1: Test Flask Server Locally**
```bash
cd backend
python app.py
```
Expected output:
```
Starting Location Tracking Service...
Server will run on host=0.0.0.0, port=5000
Local IP: 192.168.1.100
Access URL: http://192.168.1.100:5000
```

### **Step 2: Test from Computer Browser**
Open browser and go to: `http://192.168.1.100:5000/health`
Should see JSON response with status "success"

### **Step 3: Test from Phone Browser**
On your phone, open browser and go to: `http://192.168.1.100:5000/health`
Should see the same JSON response

### **Step 4: Test from Flutter App**
1. Open the Flutter app
2. Go to "Network Config" screen
3. Enter the URL: `http://192.168.1.100:5000`
4. Tap "Test Connection"
5. Should show "Backend connected successfully!"

## 🌐 **Network Configuration Examples**

### **Home Network (Common)**
```
Computer IP: 192.168.1.100
Flutter App URL: http://192.168.1.100:5000
```

### **Office Network**
```
Computer IP: 172.16.106.94
Flutter App URL: http://172.16.106.94:5000
```

### **Mobile Hotspot**
```
Computer IP: 192.168.43.100
Flutter App URL: http://192.168.43.100:5000
```

## 🛠️ **Advanced Troubleshooting**

### **Check Network Interface**
```bash
# On Windows
netsh interface ip show config

# On macOS/Linux
ifconfig
# or
ip addr
```

### **Test Network Connectivity**
```bash
# Test if port is open
telnet 192.168.1.100 5000

# Or use PowerShell
Test-NetConnection -ComputerName 192.168.1.100 -Port 5000
```

### **Check for Port Conflicts**
```bash
# Check if port 5000 is already in use
netstat -an | findstr :5000

# If port is busy, kill the process or use different port
```

## 📱 **Flutter App Debugging**

### **Enable Debug Mode**
1. In the Flutter app, go to "Start Trip" screen
2. Toggle "Debug Mode" to ON
3. Check console logs for detailed connection information

### **Check Network Status**
1. Go to "Network Config" screen
2. Look at "Backend Status" section
3. Check "Last Error" for specific error messages

### **Test Different URLs**
Try these URLs in order:
1. `http://172.16.106.94:5000` (your specified IP)
2. `http://192.168.1.100:5000` (common home network)
3. `http://10.0.0.100:5000` (some router configurations)

## 🚀 **Quick Fix Checklist**

- [ ] Flask server is running (`python app.py`)
- [ ] Server shows "Local IP: [your-ip]"
- [ ] Windows Firewall allows Python
- [ ] Both devices on same WiFi network
- [ ] Using correct IP address (not localhost)
- [ ] Using correct port (5000)
- [ ] URL format: `http://[ip]:[port]`
- [ ] No antivirus blocking connection
- [ ] Router doesn't block local connections

## 📞 **Still Having Issues?**

If you're still experiencing problems:

1. **Check the console output** when running `python app.py`
2. **Note the exact error message** from the Flutter app
3. **Verify your network setup** (router, firewall, etc.)
4. **Try a different port** (8080, 3000, etc.)
5. **Check if your ISP blocks local connections**

## 🔍 **Useful Commands**

### **Windows**
```bash
# Check IP address
ipconfig

# Check if port is listening
netstat -an | findstr :5000

# Test connection
telnet 192.168.1.100 5000
```

### **macOS/Linux**
```bash
# Check IP address
ifconfig

# Check if port is listening
netstat -an | grep :5000

# Test connection
nc -zv 192.168.1.100 5000
```

### **Flutter**
```bash
# Check device logs
flutter logs

# Hot reload if needed
flutter run --hot
```
