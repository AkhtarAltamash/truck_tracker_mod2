import 'package:permission_handler/permission_handler.dart';

class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  factory PermissionService() => _instance;
  PermissionService._internal();

  /// Request all necessary location permissions
  Future<bool> requestLocationPermissions() async {
    try {
      // Request basic location permissions
      final locationStatus = await Permission.location.request();
      final locationWhenInUseStatus = await Permission.locationWhenInUse.request();
      
      // Request background location permission (Android 10+)
      PermissionStatus backgroundLocationStatus = PermissionStatus.granted;
      if (await Permission.locationAlways.isGranted == false) {
        backgroundLocationStatus = await Permission.locationAlways.request();
      }
      
      // Request notification permission (Android 13+)
      PermissionStatus notificationStatus = PermissionStatus.granted;
      if (await Permission.notification.isGranted == false) {
        notificationStatus = await Permission.notification.request();
      }
      
      // Check if all critical permissions are granted
      final hasBasicLocation = locationStatus.isGranted || locationWhenInUseStatus.isGranted;
      final hasBackgroundLocation = backgroundLocationStatus.isGranted;
      final hasNotifications = notificationStatus.isGranted;
      
      print('Permission Status:');
      print('  Basic Location: $hasBasicLocation');
      print('  Background Location: $hasBackgroundLocation');
      print('  Notifications: $hasNotifications');
      
      return hasBasicLocation && hasBackgroundLocation && hasNotifications;
    } catch (e) {
      print('Error requesting permissions: $e');
      return false;
    }
  }

  /// Check if all required permissions are granted
  Future<bool> hasAllRequiredPermissions() async {
    try {
      final hasLocation = await Permission.location.isGranted || 
                         await Permission.locationWhenInUse.isGranted;
      final hasBackgroundLocation = await Permission.locationAlways.isGranted;
      final hasNotifications = await Permission.notification.isGranted;
      
      return hasLocation && hasBackgroundLocation && hasNotifications;
    } catch (e) {
      print('Error checking permissions: $e');
      return false;
    }
  }

  /// Check if location permissions are granted
  Future<bool> hasLocationPermissions() async {
    try {
      final hasLocation = await Permission.location.isGranted || 
                         await Permission.locationWhenInUse.isGranted;
      final hasBackgroundLocation = await Permission.locationAlways.isGranted;
      
      return hasLocation && hasBackgroundLocation;
    } catch (e) {
      print('Error checking location permissions: $e');
      return false;
    }
  }

  /// Check if notification permission is granted
  Future<bool> hasNotificationPermission() async {
    try {
      return await Permission.notification.isGranted;
    } catch (e) {
      print('Error checking notification permission: $e');
      return false;
    }
  }

  /// Open app settings if permissions are permanently denied
  Future<void> openAppSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      print('Error opening app settings: $e');
    }
  }

  /// Get detailed permission status for debugging
  Future<Map<String, bool>> getPermissionStatus() async {
    try {
      return {
        'location': await Permission.location.isGranted,
        'locationWhenInUse': await Permission.locationWhenInUse.isGranted,
        'locationAlways': await Permission.locationAlways.isGranted,
        'notification': await Permission.notification.isGranted,
      };
    } catch (e) {
      print('Error getting permission status: $e');
      return {};
    }
  }
}
