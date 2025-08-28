import 'dart:math';

class Trip {
  final String? id;
  final String truckId;
  final String licensePlate;
  final String? driverName;
  final String? notes;
  final DateTime startTime;
  DateTime? endTime; // Made mutable
  final TripLocation? startLocation;
  TripLocation? endLocation; // Made mutable
  double? distance; // in meters
  final List<TripLocation> locations;

  Trip({
    this.id,
    required this.truckId,
    required this.licensePlate,
    this.driverName,
    this.notes,
    required this.startTime,
    this.endTime,
    this.startLocation,
    this.endLocation,
    this.distance,
    List<TripLocation>? locations,
  }) : locations = locations ?? [];

  // Check if trip is currently active
  bool get isActive => endTime == null;

  // Get trip duration
  Duration? get duration {
    if (endTime == null) return null;
    return endTime!.difference(startTime);
  }

  // Get formatted duration string
  String get formattedDuration {
    final dur = duration;
    if (dur == null) return 'Active';
    
    final hours = dur.inHours;
    final minutes = dur.inMinutes % 60;
    final seconds = dur.inSeconds % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m ${seconds}s';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }

  // Get formatted distance
  String get formattedDistance {
    if (distance == null) return '0 m';
    
    if (distance! < 1000) {
      return '${distance!.toStringAsFixed(1)} m';
    } else {
      return '${(distance! / 1000).toStringAsFixed(2)} km';
    }
  }

  // Get average speed in km/h
  double? get averageSpeed {
    if (distance == null || duration == null) return null;
    
    final hours = duration!.inSeconds / 3600;
    if (hours == 0) return 0.0;
    
    return (distance! / 1000) / hours; // km/h
  }

  // Get formatted average speed
  String get formattedAverageSpeed {
    final speed = averageSpeed;
    if (speed == null) return 'N/A';
    return '${speed.toStringAsFixed(1)} km/h';
  }

  // Get total locations count
  int get totalLocations => locations.length;

  // Check if trip has valid GPS data
  bool get hasValidGPSData {
    if (locations.isEmpty) return false;
    
    // Check if we have at least 2 points for a route
    if (locations.length < 2) return false;
    
    // Check if locations are not all the same
    final first = locations.first;
    final last = locations.last;
    
    return first.lat != last.lat || first.lng != last.lng;
  }

  // Get route bounds for map display
  Map<String, double>? get routeBounds {
    if (locations.isEmpty) return null;
    
    double minLat = double.infinity;
    double maxLat = -double.infinity;
    double minLng = double.infinity;
    double maxLng = -double.infinity;
    
    for (final location in locations) {
      minLat = min(minLat, location.lat);
      maxLat = max(maxLat, location.lat);
      minLng = min(minLng, location.lng);
      maxLng = max(maxLng, location.lng);
    }
    
    return {
      'minLat': minLat,
      'maxLat': maxLat,
      'minLng': minLng,
      'maxLng': maxLng,
    };
  }

  // Get center point for map
  Map<String, double>? get routeCenter {
    if (locations.isEmpty) return null;
    
    double totalLat = 0.0;
    double totalLng = 0.0;
    
    for (final location in locations) {
      totalLat += location.lat;
      totalLng += location.lng;
    }
    
    return {
      'lat': totalLat / locations.length,
      'lng': totalLng / locations.length,
    };
  }

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'truckId': truckId,
      'licensePlate': licensePlate,
      'driverName': driverName,
      'notes': notes,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'startLocation': startLocation?.toJson(),
      'endLocation': endLocation?.toJson(),
      'distance': distance,
      'locations': locations.map((loc) => loc.toJson()).toList(),
    };
  }

  // Create from JSON
  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json['id'],
      truckId: json['truckId'],
      licensePlate: json['licensePlate'],
      driverName: json['driverName'],
      notes: json['notes'],
      startTime: DateTime.parse(json['startTime']),
      endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
      startLocation: json['startLocation'] != null 
          ? TripLocation.fromJson(json['startLocation']) 
          : null,
      endLocation: json['endLocation'] != null 
          ? TripLocation.fromJson(json['endLocation']) 
          : null,
      distance: json['distance']?.toDouble(),
      locations: (json['locations'] as List<dynamic>?)
          ?.map((loc) => TripLocation.fromJson(loc))
          .toList() ?? [],
    );
  }

  // Create a copy with updated values
  Trip copyWith({
    String? id,
    String? truckId,
    String? licensePlate,
    String? driverName,
    String? notes,
    DateTime? startTime,
    DateTime? endTime,
    TripLocation? startLocation,
    TripLocation? endLocation,
    double? distance,
    List<TripLocation>? locations,
  }) {
    return Trip(
      id: id ?? this.id,
      truckId: truckId ?? this.truckId,
      licensePlate: licensePlate ?? this.licensePlate,
      driverName: driverName ?? this.driverName,
      notes: notes ?? this.notes,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      startLocation: startLocation ?? this.startLocation,
      endLocation: endLocation ?? this.endLocation,
      distance: distance ?? this.distance,
      locations: locations ?? this.locations,
    );
  }

  @override
  String toString() {
    return 'Trip(id: $id, truckId: $truckId, licensePlate: $licensePlate, '
           'startTime: $startTime, endTime: $endTime, distance: $distance, '
           'locations: ${locations.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Trip && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

class TripLocation {
  final double lat;
  final double lng;
  final DateTime timestamp;
  final double? accuracy;
  final double? speed;
  final double? altitude;

  TripLocation({
    required this.lat,
    required this.lng,
    required this.timestamp,
    this.accuracy,
    this.speed,
    this.altitude,
  });

  // Validate GPS coordinates
  bool get isValid {
    return lat >= -90 && lat <= 90 && 
           lng >= -180 && lng <= 180 &&
           lat != 0.0 && lng != 0.0;
  }

  // Get formatted coordinates
  String get formattedCoordinates {
    return '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
  }

  // Get formatted timestamp
  String get formattedTimestamp {
    return '${timestamp.hour.toString().padLeft(2, '0')}:'
           '${timestamp.minute.toString().padLeft(2, '0')}:'
           '${timestamp.second.toString().padLeft(2, '0')}';
  }

  // Get formatted accuracy
  String get formattedAccuracy {
    if (accuracy == null) return 'N/A';
    return '${accuracy!.toStringAsFixed(1)} m';
  }

  // Get formatted speed
  String get formattedSpeed {
    if (speed == null) return 'N/A';
    return '${(speed! * 3.6).toStringAsFixed(1)} km/h'; // Convert m/s to km/h
  }

  // Get formatted altitude
  String get formattedAltitude {
    if (altitude == null) return 'N/A';
    return '${altitude!.toStringAsFixed(1)} m';
  }

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'lat': lat,
      'lng': lng,
      'timestamp': timestamp.toIso8601String(),
      'accuracy': accuracy,
      'speed': speed,
      'altitude': altitude,
    };
  }

  // Create from JSON
  factory TripLocation.fromJson(Map<String, dynamic> json) {
    return TripLocation(
      lat: json['lat'].toDouble(),
      lng: json['lng'].toDouble(),
      timestamp: DateTime.parse(json['timestamp']),
      accuracy: json['accuracy']?.toDouble(),
      speed: json['speed']?.toDouble(),
      altitude: json['altitude']?.toDouble(),
    );
  }

  // Create a copy with updated values
  TripLocation copyWith({
    double? lat,
    double? lng,
    DateTime? timestamp,
    double? accuracy,
    double? speed,
    double? altitude,
  }) {
    return TripLocation(
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      timestamp: timestamp ?? this.timestamp,
      accuracy: accuracy ?? this.accuracy,
      speed: speed ?? this.speed,
      altitude: altitude ?? this.altitude,
    );
  }

  @override
  String toString() {
    return 'TripLocation(lat: $lat, lng: $lng, timestamp: $timestamp, '
           'accuracy: $accuracy, speed: $speed, altitude: $altitude)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TripLocation &&
           other.lat == lat &&
           other.lng == lng &&
           other.timestamp == timestamp;
  }

  @override
  int get hashCode => lat.hashCode ^ lng.hashCode ^ timestamp.hashCode;
}
