import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import '../models/trip.dart';
import 'permission_service.dart';

class BackgroundLocationService {
  static const MethodChannel _channel = MethodChannel('truck_tracker/location_service');
  static const EventChannel _eventChannel = EventChannel('truck_tracker/location_events');
  
  static final BackgroundLocationService _instance = BackgroundLocationService._internal();
  factory BackgroundLocationService() => _instance;
  BackgroundLocationService._internal();

  final PermissionService _permissionService = PermissionService();
  StreamController<TripLocation>? _locationController;
  Stream<TripLocation>? _locationStream;
  bool _isServiceRunning = false;
  Trip? _currentTrip;

  // Getters
  bool get isServiceRunning => _isServiceRunning;
  Trip? get currentTrip => _currentTrip;
  Stream<TripLocation>? get locationStream => _locationStream;

  // Initialize the service
  Future<void> initialize() async {
    if (Platform.isAndroid) {
      try {
        // Check if service is already running
        final isRunning = await _channel.invokeMethod<bool>('isServiceRunning') ?? false;
        _isServiceRunning = isRunning;
        
        if (isRunning) {
          // Get current trip status from service
          final status = await _channel.invokeMethod<Map<String, dynamic>>('getServiceStatus');
          if (status != null) {
            _currentTrip = _createTripFromStatus(status);
          }
        }
      } catch (e) {
        print('Error initializing background location service: $e');
      }
    }
  }

  // Start background tracking
  Future<bool> startTracking({
    required String tripId,
    required String truckId,
    required String licensePlate,
  }) async {
    if (_isServiceRunning) {
      print('Service is already running');
      return false;
    }

    try {
      // Check and request permissions first
      final hasPermissions = await _permissionService.hasAllRequiredPermissions();
      if (!hasPermissions) {
        print('Requesting permissions...');
        final permissionsGranted = await _permissionService.requestLocationPermissions();
        if (!permissionsGranted) {
          print('Required permissions not granted');
          return false;
        }
      }

      if (Platform.isAndroid) {
        // Start Android foreground service
        final result = await _channel.invokeMethod<bool>('startTracking', {
          'trip_id': tripId,
          'truck_id': truckId,
          'license_plate': licensePlate,
        });

        if (result == true) {
          _isServiceRunning = true;
          _currentTrip = Trip(
            id: tripId,
            truckId: truckId,
            licensePlate: licensePlate,
            startTime: DateTime.now(),
            isActive: true,
          );
          
          // Start listening to location updates
          _startLocationStream();
          return true;
        }
      } else {
        // For iOS or other platforms, use Flutter geolocator
        return await _startFlutterTracking(tripId, truckId, licensePlate);
      }
    } catch (e) {
      print('Error starting tracking: $e');
    }
    
    return false;
  }

  // Stop background tracking
  Future<List<TripLocation>> stopTracking() async {
    if (!_isServiceRunning) {
      return [];
    }

    try {
      List<TripLocation> locations = [];
      
      if (Platform.isAndroid) {
        // Stop Android foreground service and get final locations
        final result = await _channel.invokeMethod<List<dynamic>>('stopTracking');
        if (result != null) {
          locations = result.map((loc) => _convertLocationData(loc)).toList();
        }
      } else {
        // Stop Flutter tracking
        locations = await _stopFlutterTracking();
      }

      _isServiceRunning = false;
      _currentTrip = null;
      _stopLocationStream();
      
      return locations;
    } catch (e) {
      print('Error stopping tracking: $e');
      return [];
    }
  }

  // Start Flutter-based tracking (fallback for non-Android platforms)
  Future<bool> _startFlutterTracking(
    String tripId,
    String truckId,
    String licensePlate,
  ) async {
    try {
      // Check permissions using permission service
      final hasPermissions = await _permissionService.hasLocationPermissions();
      if (!hasPermissions) {
        print('Location permissions not granted for Flutter tracking');
        return false;
      }

      _currentTrip = Trip(
        id: tripId,
        truckId: truckId,
        licensePlate: licensePlate,
        startTime: DateTime.now(),
        isActive: true,
      );

      _isServiceRunning = true;
      _startLocationStream();
      return true;
    } catch (e) {
      print('Error starting Flutter tracking: $e');
      return false;
    }
  }

  // Stop Flutter-based tracking
  Future<List<TripLocation>> _stopFlutterTracking() async {
    _stopLocationStream();
    return [];
  }

  // Start location stream
  void _startLocationStream() {
    _locationController = StreamController<TripLocation>.broadcast();
    _locationStream = _locationController!.stream;

    if (Platform.isAndroid) {
      // Listen to Android service events
      _eventChannel.receiveBroadcastStream().listen((event) {
        if (event is Map<String, dynamic>) {
          final location = _convertLocationData(event);
          _locationController?.add(location);
        }
      });
    } else {
      // Use Flutter geolocator for periodic updates
      _startPeriodicLocationUpdates();
    }
  }

  // Start periodic location updates for Flutter tracking
  void _startPeriodicLocationUpdates() {
    Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (!_isServiceRunning) {
        timer.cancel();
        return;
      }

      try {
        final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 3),
        );

        final location = TripLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          timestamp: DateTime.now(),
          speed: position.speed,
          altitude: position.altitude,
          accuracy: position.accuracy,
        );

        _locationController?.add(location);
      } catch (e) {
        print('Error getting location update: $e');
      }
    });
  }

  // Stop location stream
  void _stopLocationStream() {
    _locationController?.close();
    _locationController = null;
    _locationStream = null;
  }

  // Convert Android service location data to TripLocation
  TripLocation _convertLocationData(dynamic data) {
    if (data is Map<String, dynamic>) {
      return TripLocation(
        latitude: data['latitude']?.toDouble() ?? 0.0,
        longitude: data['longitude']?.toDouble() ?? 0.0,
        timestamp: DateTime.fromMillisecondsSinceEpoch(data['timestamp'] ?? 0),
        speed: data['speed']?.toDouble() ?? 0.0,
        altitude: data['altitude']?.toDouble() ?? 0.0,
        accuracy: data['accuracy']?.toDouble() ?? 0.0,
      );
    }
    
    // Fallback to current position
    return TripLocation(
      latitude: 0.0,
      longitude: 0.0,
      timestamp: DateTime.now(),
      speed: 0.0,
      altitude: 0.0,
      accuracy: 0.0,
    );
  }

  // Create Trip from service status
  Trip _createTripFromStatus(Map<String, dynamic> status) {
    return Trip(
      id: status['tripId'] ?? '',
      truckId: status['truckId'] ?? '',
      licensePlate: status['licensePlate'] ?? '',
      startTime: DateTime.fromMillisecondsSinceEpoch(status['startTime'] ?? 0),
      isActive: status['isTracking'] ?? false,
    );
  }

  // Check if service is running
  Future<bool> checkServiceStatus() async {
    if (Platform.isAndroid) {
      try {
        final isRunning = await _channel.invokeMethod<bool>('isServiceRunning') ?? false;
        _isServiceRunning = isRunning;
        return isRunning;
      } catch (e) {
        print('Error checking service status: $e');
      }
    }
    return _isServiceRunning;
  }

  // Get current service status
  Future<Map<String, dynamic>?> getServiceStatus() async {
    if (Platform.isAndroid) {
      try {
        return await _channel.invokeMethod<Map<String, dynamic>>('getServiceStatus');
      } catch (e) {
        print('Error getting service status: $e');
      }
    }
    return null;
  }

  // Check permission status
  Future<Map<String, bool>> getPermissionStatus() async {
    return await _permissionService.getPermissionStatus();
  }

  // Request permissions
  Future<bool> requestPermissions() async {
    return await _permissionService.requestLocationPermissions();
  }

  // Dispose resources
  void dispose() {
    _stopLocationStream();
  }
}
