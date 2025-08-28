import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  group('Distance Calculation Tests', () {
    test('Calculate distance between two points using Geolocator.distanceBetween', () {
      // Test coordinates (New York City to Los Angeles)
      const double lat1 = 40.7128; // NYC latitude
      const double lon1 = -74.0060; // NYC longitude
      const double lat2 = 34.0522; // LA latitude
      const double lon2 = -118.2437; // LA longitude
      
      // Calculate distance using Geolocator.distanceBetween
      final distance = Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
      
      // Expected distance is approximately 3935 km (2,445 miles)
      // Allow for some margin of error (±100 km)
      expect(distance, greaterThan(3835000)); // 3835 km
      expect(distance, lessThan(4035000));    // 4035 km
      
      print('Distance from NYC to LA: ${(distance / 1000).toStringAsFixed(2)} km');
    });

    test('Calculate distance for a trip route with multiple points', () {
      // Simulate a trip route with 5 GPS points
      final List<Map<String, double>> routePoints = [
        {'lat': 40.7128, 'lon': -74.0060}, // Start: NYC
        {'lat': 39.9526, 'lon': -75.1652}, // Philadelphia
        {'lat': 38.9072, 'lon': -77.0369}, // Washington DC
        {'lat': 36.1699, 'lon': -115.1398}, // Las Vegas
        {'lat': 34.0522, 'lon': -118.2437}, // End: LA
      ];
      
      double totalDistance = 0.0;
      
      // Calculate cumulative distance
      for (int i = 1; i < routePoints.length; i++) {
        final prev = routePoints[i - 1];
        final curr = routePoints[i];
        
        final segmentDistance = Geolocator.distanceBetween(
          prev['lat']!,
          prev['lon']!,
          curr['lat']!,
          curr['lon']!,
        );
        
        totalDistance += segmentDistance;
        
        print('Segment ${i}: ${(segmentDistance / 1000).toStringAsFixed(2)} km');
      }
      
      print('Total trip distance: ${(totalDistance / 1000).toStringAsFixed(2)} km');
      
      // Total distance should be reasonable (around 4000-5000 km)
      expect(totalDistance, greaterThan(4000000)); // 4000 km
      expect(totalDistance, lessThan(6000000));    // 6000 km
    });

    test('Calculate distance for small movements (local tracking)', () {
      // Test small movements typical of local truck tracking
      const double baseLat = 40.7128;
      const double baseLon = -74.0060;
      
      // Move 100 meters north
      final northDistance = Geolocator.distanceBetween(
        baseLat,
        baseLon,
        baseLat + 0.001, // Approximately 100m north
        baseLon,
      );
      
      // Move 100 meters east
      final eastDistance = Geolocator.distanceBetween(
        baseLat,
        baseLon,
        baseLat,
        baseLon + 0.001, // Approximately 100m east
      );
      
      print('North movement: ${northDistance.toStringAsFixed(2)}m');
      print('East movement: ${eastDistance.toStringAsFixed(2)}m');
      
      // Distances should be approximately 100m (±20m for accuracy)
      expect(northDistance, greaterThan(80));
      expect(northDistance, lessThan(120));
      expect(eastDistance, greaterThan(80));
      expect(eastDistance, lessThan(120));
    });

    test('Verify distance calculation accuracy', () {
      // Test known distances
      const double lat1 = 0.0; // Equator
      const double lon1 = 0.0; // Prime meridian
      const double lat2 = 0.0; // Equator
      const double lon2 = 1.0; // 1 degree longitude at equator
      
      final distance = Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
      
      // 1 degree of longitude at equator is approximately 111,319 meters
      // Allow for some margin of error (±5%)
      expect(distance, greaterThan(105750)); // 105.75 km
      expect(distance, lessThan(116850));    // 116.85 km
      
      print('1 degree longitude at equator: ${(distance / 1000).toStringAsFixed(2)} km');
    });
  });
}
