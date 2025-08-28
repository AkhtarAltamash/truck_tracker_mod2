import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/trip.dart';
import 'storage_service.dart';
import 'api_service.dart';

class LocationService extends ChangeNotifier {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  final StorageService _storageService = StorageService();
  final ApiService _apiService = ApiService();
  
  StreamSubscription<Position>? _positionStream;
  Trip? _currentTrip;
  List<TripLocation> _currentTripLocations = [];
  bool _isTracking = false;
  bool _backendSyncEnabled = true;
  
  // Location tracking settings
  static const Duration _locationUpdateInterval = Duration(seconds: 3);
  static const int _minDistanceForUpdate = 5; // 5 meters as int
  static const LocationAccuracy _locationAccuracy = LocationAccuracy.high;
  static const LocationPermission _locationPermission = LocationPermission.whileInUse;
  
  // Stream controllers for real-time updates
  final StreamController<Trip> _tripController = StreamController<Trip>.broadcast();
  final StreamController<List<TripLocation>> _locationsController = StreamController<List<TripLocation>>.broadcast();
  final StreamController<bool> _trackingController = StreamController<bool>.broadcast();
  final StreamController<String> _backendStatusController = StreamController<String>.broadcast();

  // Getters
  Trip? get currentTrip => _currentTrip;
  List<TripLocation> get currentTripLocations => _currentTripLocations;
  bool get isTracking => _isTracking;
  bool get backendSyncEnabled => _backendSyncEnabled;
  Stream<Trip> get tripStream => _tripController.stream;
  Stream<List<TripLocation>> get locationsStream => _locationsController.stream;
  Stream<bool> get trackingStream => _trackingController.stream;
  Stream<String> get backendStatusStream => _backendStatusController.stream;

  // Initialize location service
  Future<void> initialize() async {
    await _requestPermissions();
    await _checkForActiveTrip();
    // Don't check backend connection during initialization to avoid blocking app startup
  }

  // Request location permissions
  Future<void> _requestPermissions() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled.');
      }

      // Request permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied');
      }

      print('✅ Location permissions granted');
    } catch (e) {
      print('❌ Location permission error: $e');
      rethrow;
    }
  }

  // Check for active trip on app restart
  Future<void> _checkForActiveTrip() async {
    try {
      final activeTrip = await _storageService.getActiveTrip();
      if (activeTrip != null) {
        _currentTrip = activeTrip;
        _currentTripLocations = await _storageService.getTripLocations(activeTrip.id!);
        _isTracking = true;
        _startLocationTracking();
        print('🔄 Resumed active trip: ${activeTrip.id}');
      }
    } catch (e) {
      print('❌ Error checking for active trip: $e');
    }
  }

  // Start a new trip with instant tracking (new method)
  Future<bool> startTrip({
    required String truckId,
    required String licensePlate,
    String? driverName,
    String? notes,
  }) async {
    try {
      // Check if already tracking
      if (_isTracking) {
        print('⚠️ Already tracking a trip');
        return false;
      }

      // Get current location immediately
      print('📍 Getting initial location...');
      final initialPosition = await _getCurrentPosition();
      if (initialPosition == null) {
        print('❌ Could not get initial location');
        return false;
      }

      // Create new trip
      _currentTrip = Trip(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        truckId: truckId,
        licensePlate: licensePlate,
        driverName: driverName,
        notes: notes,
        startTime: DateTime.now(),
        startLocation: TripLocation(
          lat: initialPosition.latitude,
          lng: initialPosition.longitude,
          timestamp: DateTime.now(),
          accuracy: initialPosition.accuracy,
          speed: initialPosition.speed,
          altitude: initialPosition.altitude,
        ),
      );

      // Initialize trip locations list
      _currentTripLocations = [_currentTrip!.startLocation!];
      
      // Save trip to storage
      await _storageService.saveTrip(_currentTrip!);
      await _storageService.saveTripLocation(_currentTrip!.id!, _currentTrip!.startLocation!);
      
      // Start tracking immediately
      _isTracking = true;
      _startLocationTracking();
      
      // Notify listeners
      _tripController.add(_currentTrip!);
      _trackingController.add(true);
      _locationsController.add(_currentTripLocations);
      
      print('🚀 Trip started successfully: ${_currentTrip!.id}');
      print('📍 Initial location: ${initialPosition.latitude}, ${initialPosition.longitude}');
      
      return true;
    } catch (e) {
      print('❌ Error starting trip: $e');
      return false;
    }
  }

  // Legacy method for compatibility (calls startTrip)
  Future<String?> startTracking({
    required String truckId,
    required String licensePlate,
  }) async {
    final success = await startTrip(
      truckId: truckId,
      licensePlate: licensePlate,
    );
    
    if (success) {
      return _currentTrip?.id;
    }
    return null;
  }

  // Get current position with high accuracy
  Future<Position?> _getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: _locationAccuracy,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (e) {
      print('❌ Error getting current position: $e');
      return null;
    }
  }

  // Start continuous location tracking
  void _startLocationTracking() {
    if (_positionStream != null) {
      _positionStream!.cancel();
    }

    print('🔄 Starting continuous location tracking...');
    
    _positionStream = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: _locationAccuracy,
        distanceFilter: _minDistanceForUpdate,
        timeLimit: _locationUpdateInterval,
      ),
    ).listen(
      (Position position) {
        _onLocationUpdate(position);
      },
      onError: (error) {
        print('❌ Location stream error: $error');
      },
    );
  }

  // Handle location updates in real-time
  void _onLocationUpdate(Position position) {
    if (!_isTracking || _currentTrip == null) return;

    try {
      // Create trip location
      final tripLocation = TripLocation(
        lat: position.latitude,
        lng: position.longitude,
        timestamp: DateTime.now(),
        accuracy: position.accuracy,
        speed: position.speed,
        altitude: position.altitude,
      );

      // Add to current locations
      _currentTripLocations.add(tripLocation);
      
      // Save to local storage
      _storageService.saveTripLocation(_currentTrip!.id!, tripLocation);
      
      // Send to backend in real-time
      if (_backendSyncEnabled) {
        _sendLocationToBackend(tripLocation);
      }
      
      // Update trip distance
      _updateTripDistance();
      
      // Notify listeners
      _locationsController.add(_currentTripLocations);
      _tripController.add(_currentTrip!);
      
      print('📍 Location update: ${position.latitude}, ${position.longitude} (${_currentTripLocations.length} points)');
    } catch (e) {
      print('❌ Error processing location update: $e');
    }
  }

  // Send location to backend in real-time
  Future<void> _sendLocationToBackend(TripLocation location) async {
    try {
      if (_currentTrip != null) {
        await _apiService.updateLocation(
          deviceId: _currentTrip!.id!,
          lat: location.lat,
          lng: location.lng,
          accuracy: location.accuracy,
          speed: location.speed,
          altitude: location.altitude,
        );
      }
    } catch (e) {
      print('❌ Error sending location to backend: $e');
      _backendStatusController.add('Backend sync failed: $e');
    }
  }

  // Update trip distance based on all collected points
  void _updateTripDistance() {
    if (_currentTrip == null || _currentTripLocations.length < 2) return;

    try {
      double totalDistance = 0.0;
      
      for (int i = 1; i < _currentTripLocations.length; i++) {
        final prev = _currentTripLocations[i - 1];
        final curr = _currentTripLocations[i];
        
        final distance = Geolocator.distanceBetween(
          prev.lat,
          prev.lng,
          curr.lat,
          curr.lng,
        );
        
        totalDistance += distance;
      }
      
      _currentTrip!.distance = totalDistance;
      print('📏 Trip distance updated: ${totalDistance.toStringAsFixed(2)} meters');
    } catch (e) {
      print('❌ Error calculating trip distance: $e');
    }
  }

  // End current trip
  Future<Trip?> endTrip() async {
    try {
      if (!_isTracking || _currentTrip == null) {
        print('⚠️ No active trip to end');
        return null;
      }

      // Get final location
      final finalPosition = await _getCurrentPosition();
      if (finalPosition != null) {
        final endLocation = TripLocation(
          lat: finalPosition.latitude,
          lng: finalPosition.longitude,
          timestamp: DateTime.now(),
          accuracy: finalPosition.accuracy,
          speed: finalPosition.speed,
          altitude: finalPosition.altitude,
        );
        
        _currentTripLocations.add(endLocation);
        await _storageService.saveTripLocation(_currentTrip!.id!, endLocation);
      }

      // Stop tracking
      _stopLocationTracking();
      
      // Update trip
      _currentTrip!.endTime = DateTime.now();
      _currentTrip!.endLocation = _currentTripLocations.last;
      _updateTripDistance();
      
      // Save completed trip
      await _storageService.saveTrip(_currentTrip!);
      
      // Clear current trip
      final completedTrip = _currentTrip;
      _currentTrip = null;
      _currentTripLocations = [];
      _isTracking = false;
      
      // Notify listeners
      _trackingController.add(false);
      _tripController.add(completedTrip!);
      
      print('🏁 Trip ended successfully: ${completedTrip.id}');
      print('📊 Total locations: ${completedTrip.endLocation != null ? _currentTripLocations.length + 1 : _currentTripLocations.length}');
      print('📏 Total distance: ${completedTrip.distance?.toStringAsFixed(2)} meters');
      
      return completedTrip;
    } catch (e) {
      print('❌ Error ending trip: $e');
      return null;
    }
  }

  // Legacy method for compatibility (calls endTrip)
  Future<Trip?> stopTracking() async {
    return await endTrip();
  }

  // Stop location tracking
  void _stopLocationTracking() {
    if (_positionStream != null) {
      _positionStream!.cancel();
      _positionStream = null;
    }
    print('🛑 Location tracking stopped');
  }

  // Toggle backend synchronization
  void toggleBackendSync() {
    _backendSyncEnabled = !_backendSyncEnabled;
    print('🔄 Backend sync ${_backendSyncEnabled ? 'enabled' : 'disabled'}');
    notifyListeners();
  }

  // Update backend URL
  void updateBackendUrl(String url) {
    _apiService.updateBaseUrl(url);
    print('🔄 Backend URL updated: $url');
  }

  // Test backend connection
  Future<bool> testBackendConnection() async {
    try {
      final result = await _apiService.testBackendConnection();
      final isConnected = result != null;
      _backendStatusController.add(isConnected ? 'Connected' : 'Disconnected');
      return isConnected;
    } catch (e) {
      _backendStatusController.add('Connection failed: $e');
      return false;
    }
  }

  // Get backend status
  String getBackendStatus() {
    return _apiService.lastError ?? 'Unknown';
  }

  // Get trip statistics
  Map<String, dynamic> getTripStats() {
    if (_currentTrip == null) return {};
    
    return {
      'tripId': _currentTrip!.id,
      'duration': _currentTrip!.endTime?.difference(_currentTrip!.startTime) ?? Duration.zero,
      'distance': _currentTrip!.distance ?? 0.0,
      'locationCount': _currentTripLocations.length,
      'startTime': _currentTrip!.startTime,
      'endTime': _currentTrip!.endTime,
      'isActive': _isTracking,
    };
  }

  // Export trip data for KML/GPX
  Future<Map<String, dynamic>> exportTripData(String tripId) async {
    try {
      final trip = await _storageService.getTrip(tripId);
      if (trip == null) throw Exception('Trip not found');
      
      final locations = await _storageService.getTripLocations(tripId);
      if (locations.isEmpty) throw Exception('No locations found for trip');
      
      return {
        'trip': trip,
        'locations': locations,
        'exportTime': DateTime.now(),
        'totalPoints': locations.length,
        'totalDistance': trip.distance ?? 0.0,
        'duration': trip.endTime?.difference(trip.startTime) ?? Duration.zero,
      };
    } catch (e) {
      print('❌ Error exporting trip data: $e');
      rethrow;
    }
  }

  @override
  void dispose() {
    _stopLocationTracking();
    _tripController.close();
    _locationsController.close();
    _trackingController.close();
    _backendStatusController.close();
    super.dispose();
  }
}
