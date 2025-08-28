# Truck Tracker - Flutter Mobile App

A comprehensive truck tracking application with real-time GPS monitoring and background location services.

## 🚀 Features

### Core Functionality
- **Secure Login System** - Password-protected access (Demo: admin123)
- **Dashboard Interface** - Clean Material 3 design with quick actions
- **Trip Management** - Start, monitor, and end truck trips
- **Real-time GPS Tracking** - Live location updates every 5 seconds

### Advanced GPS Tracking
- **Background Location Service** - Continues tracking even when app is closed
- **Android Foreground Service** - Persistent notification prevents system termination
- **Real GPS Data** - Uses actual device GPS, not simulated coordinates
- **Automatic Location Updates** - Records GPS points at regular intervals

### Data Management
- **Local Storage** - All trip data saved locally using SharedPreferences
- **Data Export** - Share trips in GPX/KML format for Google Maps/Earth
- **Trip History** - View all completed trips with detailed information
- **Route Visualization** - Complete GPS route with timestamps and metadata

### Permission Management
- **Location Permissions** - ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION
- **Background Location** - ACCESS_BACKGROUND_LOCATION for continuous tracking
- **Notification Permissions** - Required for foreground service
- **Automatic Permission Requests** - User-friendly permission handling

## 🛠 Technical Implementation

### Architecture
- **Flutter Framework** - Cross-platform mobile development
- **Material 3 Design** - Modern, accessible UI components
- **Service Layer** - Background location service with Android integration
- **Local Storage** - SharedPreferences for data persistence

### Android Components
- **LocationTrackingService** - Foreground service for background GPS
- **Method Channels** - Flutter-Android communication
- **Wake Locks** - Prevents device sleep during tracking
- **Notification Channels** - Persistent tracking notifications

### GPS Features
- **Real-time Updates** - 5-second intervals with 10-meter distance threshold
- **Multi-provider Support** - GPS and Network location providers
- **Accuracy Monitoring** - Speed, altitude, and accuracy data
- **Route Calculation** - Distance and duration calculations

## 📱 User Experience

### Trip Flow
1. **Login** - Enter password (0987) to access the app
2. **Start Trip** - Verify password, enter truck details, begin tracking
3. **Live Monitoring** - Real-time GPS updates and trip statistics
4. **End Trip** - Password verification, stop tracking, save data
5. **View History** - Access past trips with export capabilities

### Background Tracking
- **Persistent Notifications** - "Truck Tracking Active" notification
- **App Independence** - Tracking continues when app is minimized
- **Battery Optimization** - Efficient GPS usage with wake locks
- **Service Recovery** - Automatic restart if service is killed

## 🔧 Setup & Installation

### Prerequisites
- Flutter SDK (latest stable version)
- Android Studio / VS Code
- Android device or emulator (API 21+)

### Dependencies
```yaml
dependencies:
  flutter: sdk: flutter
  geolocator: ^10.1.0
  shared_preferences: ^2.2.2
  permission_handler: ^11.3.1
```

### Installation
1. Clone the repository
2. Run `flutter pub get`
3. Ensure location permissions are granted
4. Run `flutter run` on Android device

### Permissions Required
- **ACCESS_FINE_LOCATION** - Precise GPS location
- **ACCESS_COARSE_LOCATION** - Approximate network location
- **ACCESS_BACKGROUND_LOCATION** - Background tracking
- **FOREGROUND_SERVICE** - Android foreground service
- **POST_NOTIFICATIONS** - Tracking notifications

## 📊 Data Export

### GPX Format
- Standard GPS exchange format
- Compatible with Google Maps, Earth, and GPS devices
- Includes timestamps, coordinates, and metadata

### KML Format
- Google Earth compatible
- Route visualization with styling
- Trip information and descriptions

## 🚨 Important Notes

### Battery Usage
- Background GPS tracking consumes battery
- Foreground service ensures reliable operation
- Optimized for minimal power consumption

### Privacy & Security
- All data stored locally on device
- No data transmitted to external servers
- Password protection for trip operations

### Device Compatibility
- Requires Android 5.0+ (API 21)
- GPS hardware required for accurate tracking
- Background location permissions may vary by device

## 🔮 Future Enhancements

- **Cloud Sync** - Backend API integration
- **Real-time Sharing** - Live trip sharing with fleet managers
- **Geofencing** - Automatic trip start/stop based on location
- **Offline Maps** - Local map storage for offline use
- **Analytics Dashboard** - Trip statistics and performance metrics

## 📄 License

This project is for educational and demonstration purposes.

## 🤝 Contributing

Feel free to submit issues and enhancement requests.

---

**Note**: This app demonstrates advanced Flutter development techniques including background services, real-time GPS tracking, and Android platform integration. Perfect for learning Flutter development and mobile app architecture.
