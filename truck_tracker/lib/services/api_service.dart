import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/trip.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Base URL configuration
  static const String _defaultBaseUrl = 'http://172.16.106.94:5000';
  static const String _fallbackBaseUrl = 'http://192.168.1.100:5000'; // Common home network
  
  String _baseUrl = _defaultBaseUrl;
  bool _isConnected = false;
  String? _lastError;

  // Getters
  String get baseUrl => _baseUrl;
  bool get isConnected => _isConnected;
  String? get lastError => _lastError;

  // Network connectivity check
  Future<bool> checkConnectivity() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      _isConnected = connectivityResult != ConnectivityResult.none;
      return _isConnected;
    } catch (e) {
      _isConnected = false;
      _lastError = 'Connectivity check failed: $e';
      return false;
    }
  }

  // Comprehensive connection test with detailed diagnostics
  Future<Map<String, dynamic>> testConnectionWithDiagnostics() async {
    print('🔍 Starting comprehensive connection test...');
    
    final diagnostics = <String, dynamic>{
      'timestamp': DateTime.now().toIso8601String(),
      'baseUrl': _baseUrl,
      'defaultUrl': _defaultBaseUrl,
      'fallbackUrl': _fallbackBaseUrl,
    };
    
    try {
      // Test basic connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      diagnostics['connectivity'] = connectivityResult.toString();
      diagnostics['hasInternet'] = connectivityResult != ConnectivityResult.none;
      
      if (!diagnostics['hasInternet']) {
        diagnostics['error'] = 'No internet connectivity available';
        diagnostics['errorType'] = 'NO_INTERNET';
        return diagnostics;
      }
      
      // Test backend reachability
      final canReach = await testBackendReachability();
      diagnostics['canReachBackend'] = canReach;
      
      if (!canReach) {
        diagnostics['error'] = 'Backend IP not reachable from device';
        diagnostics['errorType'] = 'BACKEND_UNREACHABLE';
        return diagnostics;
      }
      
      // Test full connection
      final networkInfo = await testBackendConnection();
      if (networkInfo != null) {
        diagnostics['success'] = true;
        diagnostics['networkInfo'] = networkInfo;
        diagnostics['error'] = null;
        diagnostics['errorType'] = null;
      } else {
        diagnostics['success'] = false;
        diagnostics['error'] = _lastError;
        diagnostics['errorType'] = 'CONNECTION_FAILED';
      }
      
    } catch (e) {
      diagnostics['success'] = false;
      diagnostics['error'] = 'Exception during test: $e';
      diagnostics['errorType'] = 'EXCEPTION';
    }
    
    print('🔍 Diagnostics complete: $diagnostics');
    return diagnostics;
  }

  // Test if device can reach the backend IP
  Future<bool> testBackendReachability() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/network_info'), // This endpoint is typically used for backend info, but can be used for a simple ping
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 5)); // Shorter timeout for reachability check

      return response.statusCode == 200;
    } catch (e) {
      print('💥 Backend reachability check failed: $e');
      return false;
    }
  }

  // Auto-detect backend IP address
  Future<String?> autoDetectBackendIP() async {
    print('🔍 Auto-detecting backend IP address...');
    
    // Common local network IP ranges to try
    final List<String> possibleIPs = [
      '192.168.1.100',  // Common home router
      '192.168.0.100',  // Alternative home router
      '10.0.2.2',       // Android emulator localhost
      '10.0.3.2',       // Genymotion emulator
      '172.16.106.94',  // Your specified IP
    ];
    
    for (final ip in possibleIPs) {
      try {
        print('🔍 Testing IP: $ip');
        final response = await http.get(
          Uri.parse('http://$ip:5000/health'),
          headers: {'Content-Type': 'application/json'},
        ).timeout(const Duration(seconds: 3));
        
        if (response.statusCode == 200) {
          print('✅ Found working backend at: $ip');
          return ip;
        }
      } catch (e) {
        print('❌ IP $ip not reachable: $e');
      }
    }
    
    print('❌ No working backend IP found');
    return null;
  }

  // Test backend connection and get network info
  Future<Map<String, dynamic>?> testBackendConnection() async {
    print('🔍 Testing backend connection to: $_baseUrl');
    
    // First try auto-detecting the backend IP
    final workingIP = await autoDetectBackendIP();
    if (workingIP != null && workingIP != _baseUrl.split(':')[0].split('//')[1]) {
      print('🔄 Updating base URL to working IP: $workingIP');
      _baseUrl = 'http://$workingIP:5000';
    }
    
    try {
      // Try the configured base URL first
      print('📡 Attempting connection to: $_baseUrl/network_info');
      final response = await http.get(
        Uri.parse('$_baseUrl/network_info'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ Successfully parsed response: $data');
        if (data['status'] == 'success') {
          _lastError = null;
          print('🎉 Backend connection successful!');
          return data['data'];
        } else {
          print('❌ Response status not success: ${data['status']}');
        }
      } else {
        print('❌ HTTP error: ${response.statusCode}');
      }
    } catch (e) {
      print('💥 Connection error: $e');
      _lastError = 'Connection failed: $e';
    }

    // Try fallback URL if main URL fails
    print('🔄 Trying fallback URL: $_fallbackBaseUrl');
    try {
      final fallbackResponse = await http.get(
        Uri.parse('$_fallbackBaseUrl/network_info'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      print('📥 Fallback response status: ${fallbackResponse.statusCode}');
      print('📥 Fallback response body: ${fallbackResponse.body}');

      if (fallbackResponse.statusCode == 200) {
        final data = jsonDecode(fallbackResponse.body);
        if (data['status'] == 'success') {
          _baseUrl = _fallbackBaseUrl;
          _lastError = null;
          print('🎉 Fallback connection successful!');
          return data['data'];
        }
      }
    } catch (e) {
      print('💥 Fallback connection error: $e');
      _lastError = 'Fallback connection also failed: $e';
    }

    print('❌ All connection attempts failed');
    return null;
  }

  // Update base URL
  void updateBaseUrl(String newBaseUrl) {
    _baseUrl = newBaseUrl;
  }

  // Health check
  Future<Map<String, dynamic>?> healthCheck() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/health'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          _lastError = null;
          return data;
        }
      }
      
      _lastError = 'Health check failed: ${response.statusCode}';
      return null;
    } catch (e) {
      _lastError = 'Health check error: $e';
      return null;
    }
  }

  // Update location on backend
  Future<bool> updateLocation({
    required String deviceId,
    required double lat,
    required double lng,
    double? accuracy,
    double? speed,
    double? altitude,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/update_location'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'device_id': deviceId,
          'lat': lat,
          'lng': lng,
          'accuracy': accuracy,
          'speed': speed,
          'altitude': altitude,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          print('✅ Location updated on backend: $deviceId');
          return true;
        }
      }

      print('❌ Failed to update location: ${response.statusCode}');
      _lastError = 'HTTP ${response.statusCode}: ${response.body}';
      return false;
    } catch (e) {
      print('❌ Error updating location: $e');
      _lastError = e.toString();
      return false;
    }
  }

  // Get all locations from backend
  Future<Map<String, dynamic>?> getLocations({
    String? deviceId,
    int limit = 100,
    String? since,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (deviceId != null) queryParams['device_id'] = deviceId;
      if (limit != 100) queryParams['limit'] = limit.toString();
      if (since != null) queryParams['since'] = since;

      final uri = Uri.parse('$_baseUrl/get_locations').replace(queryParameters: queryParams);
      
      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          _lastError = null;
          return data;
        }
      }
      
      _lastError = 'Get locations failed: ${response.statusCode} - ${response.body}';
      return null;
    } catch (e) {
      _lastError = 'Get locations error: $e';
      return null;
    }
  }

  // Get locations for specific device
  Future<Map<String, dynamic>?> getDeviceLocations({
    required String deviceId,
    int limit = 100,
    String? since,
  }) async {
    try {
      final queryParams = <String, String>{};
      if (limit != 100) queryParams['limit'] = limit.toString();
      if (since != null) queryParams['since'] = since;

      final uri = Uri.parse('$_baseUrl/get_device_locations/$deviceId').replace(queryParameters: queryParams);
      
      final response = await http.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          _lastError = null;
          return data;
        }
      }
      
      _lastError = 'Get device locations failed: ${response.statusCode} - ${response.body}';
      return null;
    } catch (e) {
      _lastError = 'Get device locations error: $e';
      return null;
    }
  }

  // Clear device locations
  Future<bool> clearDeviceLocations(String deviceId) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/clear_device_locations/$deviceId'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          _lastError = null;
          return true;
        }
      }
      
      _lastError = 'Clear device locations failed: ${response.statusCode} - ${response.body}';
      return false;
    } catch (e) {
      _lastError = 'Clear device locations error: $e';
      return false;
    }
  }

  // Clear all locations
  Future<bool> clearAllLocations() async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/clear_all_locations'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          _lastError = null;
          return true;
        }
      }
      
      _lastError = 'Clear all locations failed: ${response.statusCode} - ${response.body}';
      return false;
    } catch (e) {
      _lastError = 'Clear all locations error: $e';
      return false;
    }
  }

  // Sync trip data to backend
  Future<bool> syncTripData(Trip trip, List<TripLocation> locations) async {
    try {
      print('🔄 Syncing trip data to backend: ${trip.id}');
      
      // Send each location to backend
      for (final location in locations) {
        final success = await updateLocation(
          deviceId: trip.id ?? 'unknown',
          lat: location.lat,
          lng: location.lng,
          accuracy: location.accuracy,
          speed: location.speed,
          altitude: location.altitude,
        );
        
        if (!success) {
          print('❌ Failed to sync location: ${location.formattedCoordinates}');
          return false;
        }
      }
      
      print('✅ Trip data synced successfully: ${locations.length} locations');
      return true;
    } catch (e) {
      print('❌ Error syncing trip data: $e');
      _lastError = e.toString();
      return false;
    }
  }

  // Get network status
  Map<String, dynamic> getNetworkStatus() {
    return {
      'isConnected': _isConnected,
      'baseUrl': _baseUrl,
      'lastError': _lastError,
      'defaultUrl': _defaultBaseUrl,
      'fallbackUrl': _fallbackBaseUrl,
    };
  }

  // Reset connection to default
  void resetConnection() {
    _baseUrl = _defaultBaseUrl;
    _lastError = null;
    _isConnected = false;
    print('🔄 Reset connection to default: $_baseUrl');
  }

  // Get device's local network information
  Future<Map<String, dynamic>> getDeviceNetworkInfo() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      return {
        'connectivity': connectivityResult.toString(),
        'hasInternet': connectivityResult != ConnectivityResult.none,
        'baseUrl': _baseUrl,
        'defaultUrl': _defaultBaseUrl,
        'fallbackUrl': _fallbackBaseUrl,
        'lastError': _lastError,
        'isConnected': _isConnected,
        'troubleshooting': [
          '1. Make sure Flask backend is running on your computer',
          '2. Check if phone and computer are connected to same WiFi',
          '3. Find your computer\'s local IP address:',
          '   - Windows: Run "ipconfig" in Command Prompt',
          '   - Look for "IPv4 Address" under your WiFi adapter',
          '   - Use that IP instead of 172.16.106.94',
          '4. Make sure firewall allows connections on port 5000',
          '5. Try running: python app.py --host 0.0.0.0 --port 5000'
        ],
      };
    } catch (e) {
      return {
        'error': 'Failed to get network info: $e',
        'baseUrl': _baseUrl,
        'defaultUrl': _defaultBaseUrl,
        'fallbackUrl': _fallbackBaseUrl,
      };
    }
  }
}
