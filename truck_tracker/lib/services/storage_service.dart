import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/trip.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  Database? _database;
  static const String _databaseName = 'truck_tracker.db';
  static const int _databaseVersion = 2;

  // Database initialization
  Future<void> initialize() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, _databaseName);
    
    _database = await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    
    print('✅ Database initialized successfully');
  }

  // Create database tables
  Future<void> _onCreate(Database db, int version) async {
    // Trips table
    await db.execute('''
      CREATE TABLE trips (
        id TEXT PRIMARY KEY,
        truckId TEXT NOT NULL,
        licensePlate TEXT NOT NULL,
        driverName TEXT,
        notes TEXT,
        startTime TEXT NOT NULL,
        endTime TEXT,
        startLat REAL,
        startLng REAL,
        endLat REAL,
        endLng REAL,
        distance REAL,
        created_at TEXT NOT NULL
      )
    ''');

    // Trip locations table
    await db.execute('''
      CREATE TABLE trip_locations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tripId TEXT NOT NULL,
        lat REAL NOT NULL,
        lng REAL NOT NULL,
        timestamp TEXT NOT NULL,
        accuracy REAL,
        speed REAL,
        altitude REAL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (tripId) REFERENCES trips (id) ON DELETE CASCADE
      )
    ''');

    // Create indexes
    await db.execute('CREATE INDEX idx_trip_locations_tripId ON trip_locations(tripId)');
    await db.execute('CREATE INDEX idx_trips_startTime ON trips(startTime)');
    
    print('✅ Database tables created successfully');
  }

  // Upgrade database
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add new columns for version 2
      await db.execute('ALTER TABLE trips ADD COLUMN driverName TEXT');
      await db.execute('ALTER TABLE trips ADD COLUMN notes TEXT');
      await db.execute('ALTER TABLE trips ADD COLUMN startLat REAL');
      await db.execute('ALTER TABLE trips ADD COLUMN startLng REAL');
      await db.execute('ALTER TABLE trips ADD COLUMN endLat REAL');
      await db.execute('ALTER TABLE trips ADD COLUMN endLng REAL');
      
      print('✅ Database upgraded to version 2');
    }
  }

  // Save trip to database
  Future<void> saveTrip(Trip trip) async {
    if (_database == null) await initialize();
    
    final tripData = {
      'id': trip.id,
      'truckId': trip.truckId,
      'licensePlate': trip.licensePlate,
      'driverName': trip.driverName,
      'notes': trip.notes,
      'startTime': trip.startTime.toIso8601String(),
      'endTime': trip.endTime?.toIso8601String(),
      'startLat': trip.startLocation?.lat,
      'startLng': trip.startLocation?.lng,
      'endLat': trip.endLocation?.lat,
      'endLng': trip.endLocation?.lng,
      'distance': trip.distance,
      'created_at': DateTime.now().toIso8601String(),
    };

    await _database!.insert(
      'trips',
      tripData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    
    print('✅ Trip saved: ${trip.id}');
  }

  // Save trip location to database
  Future<void> saveTripLocation(String tripId, TripLocation location) async {
    if (_database == null) await initialize();
    
    final locationData = {
      'tripId': tripId,
      'lat': location.lat,
      'lng': location.lng,
      'timestamp': location.timestamp.toIso8601String(),
      'accuracy': location.accuracy,
      'speed': location.speed,
      'altitude': location.altitude,
      'created_at': DateTime.now().toIso8601String(),
    };

    await _database!.insert('trip_locations', locationData);
    
    print('✅ Location saved for trip: $tripId');
  }

  // Get trip by ID
  Future<Trip?> getTrip(String tripId) async {
    if (_database == null) await initialize();
    
    final List<Map<String, dynamic>> tripMaps = await _database!.query(
      'trips',
      where: 'id = ?',
      whereArgs: [tripId],
    );

    if (tripMaps.isEmpty) return null;

    final tripMap = tripMaps.first;
    final locations = await getTripLocations(tripId);
    
    // Create start location if available
    TripLocation? startLocation;
    if (tripMap['startLat'] != null && tripMap['startLng'] != null) {
      startLocation = TripLocation(
        lat: tripMap['startLat'] as double,
        lng: tripMap['startLng'] as double,
        timestamp: DateTime.parse(tripMap['startTime']),
        accuracy: 0.0,
        speed: 0.0,
        altitude: 0.0,
      );
    }

    // Create end location if available
    TripLocation? endLocation;
    if (tripMap['endLat'] != null && tripMap['endLng'] != null) {
      endLocation = TripLocation(
        lat: tripMap['endLat'] as double,
        lng: tripMap['endLng'] as double,
        timestamp: tripMap['endTime'] != null 
            ? DateTime.parse(tripMap['endTime']) 
            : DateTime.now(),
        accuracy: 0.0,
        speed: 0.0,
        altitude: 0.0,
      );
    }

    return Trip(
      id: tripMap['id'] as String,
      truckId: tripMap['truckId'] as String,
      licensePlate: tripMap['licensePlate'] as String,
      driverName: tripMap['driverName'] as String?,
      notes: tripMap['notes'] as String?,
      startTime: DateTime.parse(tripMap['startTime']),
      endTime: tripMap['endTime'] != null ? DateTime.parse(tripMap['endTime']) : null,
      startLocation: startLocation,
      endLocation: endLocation,
      distance: tripMap['distance']?.toDouble(),
      locations: locations,
    );
  }

  // Get all trips
  Future<List<Trip>> getAllTrips() async {
    if (_database == null) await initialize();
    
    final List<Map<String, dynamic>> tripMaps = await _database!.query(
      'trips',
      orderBy: 'startTime DESC',
    );

    final List<Trip> trips = [];
    for (final tripMap in tripMaps) {
      final trip = await getTrip(tripMap['id'] as String);
      if (trip != null) {
        trips.add(trip);
      }
    }

    return trips;
  }

  // Get active trip (trip without end time)
  Future<Trip?> getActiveTrip() async {
    if (_database == null) await initialize();
    
    final List<Map<String, dynamic>> tripMaps = await _database!.query(
      'trips',
      where: 'endTime IS NULL',
      orderBy: 'startTime DESC',
      limit: 1,
    );

    if (tripMaps.isEmpty) return null;

    return await getTrip(tripMaps.first['id'] as String);
  }

  // Get trip locations
  Future<List<TripLocation>> getTripLocations(String tripId) async {
    if (_database == null) await initialize();
    
    final List<Map<String, dynamic>> locationMaps = await _database!.query(
      'trip_locations',
      where: 'tripId = ?',
      whereArgs: [tripId],
      orderBy: 'timestamp ASC',
    );

    return locationMaps.map((map) => TripLocation(
      lat: map['lat'] as double,
      lng: map['lng'] as double,
      timestamp: DateTime.parse(map['timestamp']),
      accuracy: map['accuracy']?.toDouble(),
      speed: map['speed']?.toDouble(),
      altitude: map['altitude']?.toDouble(),
    )).toList();
  }

  // Update trip distance
  Future<void> updateTripDistance(String tripId, double distance) async {
    if (_database == null) await initialize();
    
    await _database!.update(
      'trips',
      {'distance': distance},
      where: 'id = ?',
      whereArgs: [tripId],
    );
    
    print('✅ Trip distance updated: $tripId - ${distance.toStringAsFixed(2)}m');
  }

  // Delete trip and all its locations
  Future<void> deleteTrip(String tripId) async {
    if (_database == null) await initialize();
    
    await _database!.transaction((txn) async {
      // Delete locations first
      await txn.delete(
        'trip_locations',
        where: 'tripId = ?',
        whereArgs: [tripId],
      );
      
      // Delete trip
      await txn.delete(
        'trips',
        where: 'id = ?',
        whereArgs: [tripId],
      );
    });
    
    print('✅ Trip deleted: $tripId');
  }

  // Clear all data
  Future<void> clearAllData() async {
    if (_database == null) await initialize();
    
    await _database!.transaction((txn) async {
      await txn.delete('trip_locations');
      await txn.delete('trips');
    });
    
    print('✅ All data cleared');
  }

  // Get database statistics
  Future<Map<String, dynamic>> getDatabaseStats() async {
    if (_database == null) await initialize();
    
    final tripCount = Sqflite.firstIntValue(
      await _database!.rawQuery('SELECT COUNT(*) FROM trips')
    ) ?? 0;
    
    final locationCount = Sqflite.firstIntValue(
      await _database!.rawQuery('SELECT COUNT(*) FROM trip_locations')
    ) ?? 0;
    
    final activeTripCount = Sqflite.firstIntValue(
      await _database!.rawQuery('SELECT COUNT(*) FROM trips WHERE endTime IS NULL')
    ) ?? 0;
    
    return {
      'total_trips': tripCount,
      'total_locations': locationCount,
      'active_trips': activeTripCount,
      'database_version': _databaseVersion,
    };
  }

  // Add sample trips for testing
  Future<void> addSampleTrips() async {
    if (_database == null) await initialize();
    
    // Check if we already have trips
    final existingTrips = await getAllTrips();
    if (existingTrips.isNotEmpty) {
      print('ℹ️ Sample trips already exist, skipping...');
      return;
    }

    // Create sample trip 1
    final sampleTrip1 = Trip(
      id: 'sample_1',
      truckId: 'TRUCK001',
      licensePlate: 'ABC-123',
      driverName: 'John Doe',
      notes: 'Sample delivery trip',
      startTime: DateTime.now().subtract(const Duration(hours: 2)),
      endTime: DateTime.now().subtract(const Duration(hours: 1)),
      startLocation: TripLocation(
        lat: 40.7128,
        lng: -74.0060,
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        accuracy: 5.0,
        speed: 0.0,
        altitude: 10.0,
      ),
      endLocation: TripLocation(
        lat: 40.7589,
        lng: -73.9851,
        timestamp: DateTime.now().subtract(const Duration(hours: 1)),
        accuracy: 5.0,
        speed: 0.0,
        altitude: 15.0,
      ),
      distance: 5000.0,
    );

    // Create sample trip 2
    final sampleTrip2 = Trip(
      id: 'sample_2',
      truckId: 'TRUCK002',
      licensePlate: 'XYZ-789',
      driverName: 'Jane Smith',
      notes: 'Sample pickup trip',
      startTime: DateTime.now().subtract(const Duration(hours: 4)),
      endTime: DateTime.now().subtract(const Duration(hours: 3)),
      startLocation: TripLocation(
        lat: 40.7505,
        lng: -73.9934,
        timestamp: DateTime.now().subtract(const Duration(hours: 4)),
        accuracy: 5.0,
        speed: 0.0,
        altitude: 12.0,
      ),
      endLocation: TripLocation(
        lat: 40.7484,
        lng: -73.9857,
        timestamp: DateTime.now().subtract(const Duration(hours: 3)),
        accuracy: 5.0,
        speed: 0.0,
        altitude: 18.0,
      ),
      distance: 3000.0,
    );

    // Save sample trips
    await saveTrip(sampleTrip1);
    await saveTrip(sampleTrip2);

    // Add sample locations for trip 1
    final sampleLocations1 = [
      TripLocation(lat: 40.7128, lng: -74.0060, timestamp: DateTime.now().subtract(const Duration(hours: 2)), accuracy: 5.0, speed: 0.0, altitude: 10.0),
      TripLocation(lat: 40.7200, lng: -74.0000, timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 45)), accuracy: 5.0, speed: 15.0, altitude: 12.0),
      TripLocation(lat: 40.7300, lng: -73.9900, timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 30)), accuracy: 5.0, speed: 20.0, altitude: 14.0),
      TripLocation(lat: 40.7400, lng: -73.9800, timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 15)), accuracy: 5.0, speed: 18.0, altitude: 13.0),
      TripLocation(lat: 40.7500, lng: -73.9700, timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 0)), accuracy: 5.0, speed: 12.0, altitude: 15.0),
      TripLocation(lat: 40.7589, lng: -73.9851, timestamp: DateTime.now().subtract(const Duration(hours: 1)), accuracy: 5.0, speed: 0.0, altitude: 15.0),
    ];

    for (final location in sampleLocations1) {
      await saveTripLocation(sampleTrip1.id!, location);
    }

    // Add sample locations for trip 2
    final sampleLocations2 = [
      TripLocation(lat: 40.7505, lng: -73.9934, timestamp: DateTime.now().subtract(const Duration(hours: 4)), accuracy: 5.0, speed: 0.0, altitude: 12.0),
      TripLocation(lat: 40.7490, lng: -73.9900, timestamp: DateTime.now().subtract(const Duration(hours: 3, minutes: 45)), accuracy: 5.0, speed: 10.0, altitude: 14.0),
      TripLocation(lat: 40.7480, lng: -73.9880, timestamp: DateTime.now().subtract(const Duration(hours: 3, minutes: 30)), accuracy: 5.0, speed: 8.0, altitude: 16.0),
      TripLocation(lat: 40.7484, lng: -73.9857, timestamp: DateTime.now().subtract(const Duration(hours: 3)), accuracy: 5.0, speed: 0.0, altitude: 18.0),
    ];

    for (final location in sampleLocations2) {
      await saveTripLocation(sampleTrip2.id!, location);
    }

    print('✅ Sample trips added successfully');
  }

  // Close database
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      print('✅ Database closed');
    }
  }
}
