# Real-Time Tracking Testing Guide

## 🚀 Testing the Real-Time GPS Tracking Features

### Prerequisites
- Android device with GPS enabled
- Location services turned on
- App installed with all permissions granted

### 🔐 Permission Setup

#### 1. Enable Background Location (Android 10+)
1. Go to **Settings > Apps > Truck Tracker > Permissions**
2. Enable **Location** permission
3. Tap **Location** and select **Allow all the time**
4. Enable **Notifications** permission

#### 2. Battery Optimization Exemptions
1. Go to **Settings > Apps > Truck Tracker > Battery**
2. Select **Unrestricted** or **Don't optimize**
3. This ensures the foreground service continues running

### 📱 Testing Steps

#### Step 1: Start a Trip
1. Open the app and login with password: `admin123`
2. Tap **Start Trip** on the dashboard
3. Enter password: `0987`
4. Fill in truck details:
   - Truck ID: `TRUCK001`
   - License Plate: `ABC123`
5. Tap **Start Trip**

#### Step 2: Verify Background Tracking
1. **Check Notification**: You should see "Truck Tracking Active" notification
2. **Verify GPS Updates**: Watch the live distance counter increase
3. **Background Test**: 
   - Minimize the app (don't close it)
   - Lock the screen
   - Wait 1-2 minutes
   - Unlock and return to app
   - Verify distance has increased

#### Step 3: Test App Closure
1. **Close App Completely**:
   - Swipe up from bottom (or use recent apps)
   - Swipe the app away
2. **Wait 2-3 minutes** while moving
3. **Reopen App**: 
   - App should detect active trip
   - Distance should show accumulated value
   - GPS points count should increase

#### Step 4: End Trip
1. Tap **End Trip** button
2. Enter password: `0987`
3. Verify trip is saved
4. Check **Past Trips** screen

#### Step 5: Export Data
1. Go to **Past Trips** screen
2. Select a completed trip
3. Tap **Share GPX** or **Share KML**
4. Verify file is generated and shareable

### 🧪 Debug Mode

#### Enable Debug Logging
1. In **Start Trip** screen, tap the bug icon (🐛) in app bar
2. Check console logs for:
   - Permission status
   - GPS updates
   - Distance calculations
   - Storage operations

#### Debug Output Examples
```
Debug mode enabled
Permission Status:
  Basic Location: true
  Background Location: true
  Notifications: true
Started tracking trip: TRIP_1234567890_123 at 2024-01-15T10:30:00.000Z
Location update: 40.7128, -74.0060
  Accuracy: 5.0m
  Speed: 2.5m/s
  Altitude: 10.0m
  Distance delta: 15.23m
  Total distance: 45.67m
```

### 📊 Expected Behavior

#### GPS Accuracy
- **Update Frequency**: Every 5 seconds
- **Distance Filter**: 5 meters minimum movement
- **Accuracy**: ±5-10 meters (depending on GPS signal)
- **Real Coordinates**: No synthetic/mock data

#### Distance Calculation
- **Method**: Uses `Geolocator.distanceBetween()`
- **Unit**: Meters (displayed in m/km)
- **Cumulative**: Running sum of all segments
- **Real-time**: Updates with each GPS point

#### Background Service
- **Notification**: Persistent "Truck Tracking Active"
- **Survival**: Continues when app is closed
- **Recovery**: Automatically restarts if killed
- **Battery**: Optimized with wake locks

### 🚨 Troubleshooting

#### Common Issues

**1. Location Not Updating**
- Check GPS is enabled
- Verify location permissions
- Ensure app has background location access
- Check battery optimization settings

**2. Background Service Stops**
- Verify notification permissions
- Check battery optimization
- Ensure foreground service type is set to "location"

**3. Distance Not Calculating**
- Check debug mode for GPS updates
- Verify coordinates are changing
- Check storage service is working

**4. App Crashes on Start**
- Check all required permissions
- Verify SQLite database initialization
- Check foreground service setup

#### Debug Commands

```bash
# Run tests
flutter test test/distance_calculation_test.dart

# Check app logs
flutter logs

# Verify permissions
adb shell dumpsys package com.example.truck_tracker | grep permission
```

### 📱 Device-Specific Testing

#### Google Pixel (Recommended)
1. **Enable Developer Options**:
   - Settings > About Phone > Tap Build Number 7 times
2. **Background Process Limits**: Set to "No background processes"
3. **Don't Keep Activities**: Disabled
4. **Background Location**: Always allow

#### Other Android Devices
- Follow similar permission setup
- May need device-specific battery optimization settings
- Some devices require additional background app refresh settings

### 🔍 Validation Checklist

- [ ] Trip starts with real GPS coordinates
- [ ] Distance updates in real-time
- [ ] Background service continues when app closed
- [ ] Trip data persists after app restart
- [ ] GPX/KML export works correctly
- [ ] No synthetic coordinates used
- [ ] Distance calculation uses Geolocator.distanceBetween
- [ ] All GPS points saved to local storage
- [ ] Foreground notification remains visible
- [ ] Trip survives device sleep/wake cycles

### 📈 Performance Metrics

#### Expected Results
- **GPS Update Rate**: 5-10 seconds
- **Distance Accuracy**: ±5-10 meters
- **Background Survival**: 95%+ uptime
- **Data Persistence**: 100% GPS points saved
- **Export Speed**: <2 seconds for typical trips

#### Benchmark Tests
1. **Short Trip**: 5 minutes, 10 GPS points
2. **Medium Trip**: 30 minutes, 50 GPS points  
3. **Long Trip**: 2 hours, 200+ GPS points
4. **Background Test**: 1 hour with app closed

### 🎯 Success Criteria

A successful test demonstrates:
1. **Real GPS tracking** with actual device coordinates
2. **Continuous background operation** when app is closed
3. **Accurate distance calculation** using proper geodesic formulas
4. **Persistent data storage** that survives app restarts
5. **Professional export formats** (GPX/KML) for external tools

---

**Note**: This testing guide covers the core real-time tracking functionality. For production deployment, additional testing should include edge cases, error handling, and performance under various network/GPS conditions.
