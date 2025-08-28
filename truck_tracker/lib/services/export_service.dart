import 'dart:io';
import 'dart:math';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/trip.dart';

class ExportService {
  static final ExportService _instance = ExportService._internal();
  factory ExportService() => _instance;
  ExportService._internal();

  // Export trip to KML format for Google Earth
  Future<String> exportToKML(Trip trip) async {
    try {
      final buffer = StringBuffer();
      
      // KML header
      buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
      buffer.writeln('<kml xmlns="http://www.opengis.net/kml/2.2">');
      buffer.writeln('  <Document>');
      
      // Document metadata
      buffer.writeln('    <name>Trip ${trip.id}</name>');
      buffer.writeln('    <description>');
      buffer.writeln('      Truck ID: ${trip.truckId}');
      buffer.writeln('      License Plate: ${trip.licensePlate}');
      if (trip.driverName != null) buffer.writeln('      Driver: ${trip.driverName}');
      if (trip.notes != null) buffer.writeln('      Notes: ${trip.notes}');
      buffer.writeln('      Start Time: ${_formatDateTime(trip.startTime)}');
      if (trip.endTime != null) buffer.writeln('      End Time: ${_formatDateTime(trip.endTime!)}');
      buffer.writeln('      Duration: ${trip.formattedDuration}');
      buffer.writeln('      Distance: ${trip.formattedDistance}');
      buffer.writeln('      Total Points: ${trip.totalLocations}');
      buffer.writeln('    </description>');
      
      // Style for the route line
      buffer.writeln('    <Style id="routeStyle">');
      buffer.writeln('      <LineStyle>');
      buffer.writeln('        <color>ff0000ff</color>'); // Red color
      buffer.writeln('        <width>4</width>');
      buffer.writeln('      </LineStyle>');
      buffer.writeln('      <PolyStyle>');
      buffer.writeln('        <color>800000ff</color>'); // Semi-transparent red
      buffer.writeln('      </PolyStyle>');
      buffer.writeln('    </Style>');
      
      // Style for start point
      buffer.writeln('    <Style id="startStyle">');
      buffer.writeln('      <IconStyle>');
      buffer.writeln('        <color>ff00ff00</color>'); // Green
      buffer.writeln('        <scale>1.2</scale>');
      buffer.writeln('      </IconStyle>');
      buffer.writeln('    </Style>');
      
      // Style for end point
      buffer.writeln('    <Style id="endStyle">');
      buffer.writeln('      <IconStyle>');
      buffer.writeln('        <color>ffff0000</color>'); // Red
      buffer.writeln('        <scale>1.2</scale>');
      buffer.writeln('      </IconStyle>');
      buffer.writeln('    </Style>');
      
      // Start point marker
      if (trip.startLocation != null) {
        buffer.writeln('    <Placemark>');
        buffer.writeln('      <name>Start Point</name>');
        buffer.writeln('      <description>Trip started here at ${_formatDateTime(trip.startTime)}</description>');
        buffer.writeln('      <styleUrl>#startStyle</styleUrl>');
        buffer.writeln('      <Point>');
        buffer.writeln('        <coordinates>${trip.startLocation!.lng},${trip.startLocation!.lat}</coordinates>');
        buffer.writeln('      </Point>');
        buffer.writeln('    </Placemark>');
      }
      
      // Route line (main track)
      if (trip.locations.isNotEmpty) {
        buffer.writeln('    <Placemark>');
        buffer.writeln('      <name>Trip Route</name>');
        buffer.writeln('      <description>Complete route from start to end</description>');
        buffer.writeln('      <styleUrl>#routeStyle</styleUrl>');
        buffer.writeln('      <LineString>');
        buffer.writeln('        <coordinates>');
        
        // Add start location if available
        if (trip.startLocation != null) {
          buffer.writeln('          ${trip.startLocation!.lng},${trip.startLocation!.lat}');
        }
        
        // Add all route points
        for (final location in trip.locations) {
          buffer.writeln('          ${location.lng},${location.lat}');
        }
        
        // Add end location if available
        if (trip.endLocation != null) {
          buffer.writeln('          ${trip.endLocation!.lng},${trip.endLocation!.lat}');
        }
        
        buffer.writeln('        </coordinates>');
        buffer.writeln('      </LineString>');
        buffer.writeln('    </Placemark>');
      }
      
      // End point marker
      if (trip.endLocation != null) {
        buffer.writeln('    <Placemark>');
        buffer.writeln('      <name>End Point</name>');
        buffer.writeln('      <description>Trip ended here at ${_formatDateTime(trip.endTime!)}</description>');
        buffer.writeln('      <styleUrl>#endStyle</styleUrl>');
        buffer.writeln('      <Point>');
        buffer.writeln('        <coordinates>${trip.endLocation!.lng},${trip.endLocation!.lat}</coordinates>');
        buffer.writeln('      </Point>');
        buffer.writeln('    </Placemark>');
      }
      
      // Individual location points with timestamps
      if (trip.locations.isNotEmpty) {
        buffer.writeln('    <Placemark>');
        buffer.writeln('      <name>Location Points</name>');
        buffer.writeln('      <description>All GPS points recorded during the trip</description>');
        buffer.writeln('      <MultiGeometry>');
        
        for (int i = 0; i < trip.locations.length; i++) {
          final location = trip.locations[i];
          buffer.writeln('        <Point>');
          buffer.writeln('          <description>');
          buffer.writeln('            Point ${i + 1}');
          buffer.writeln('            Time: ${_formatDateTime(location.timestamp)}');
          buffer.writeln('            Accuracy: ${location.formattedAccuracy}');
          if (location.speed != null) buffer.writeln('            Speed: ${location.formattedSpeed}');
          if (location.altitude != null) buffer.writeln('            Altitude: ${location.formattedAltitude}');
          buffer.writeln('          </description>');
          buffer.writeln('          <coordinates>${location.lng},${location.lat}</coordinates>');
          buffer.writeln('        </Point>');
        }
        
        buffer.writeln('      </MultiGeometry>');
        buffer.writeln('    </Placemark>');
      }
      
      buffer.writeln('  </Document>');
      buffer.writeln('</kml>');
      
      return buffer.toString();
    } catch (e) {
      throw Exception('Failed to generate KML: $e');
    }
  }

  // Export trip to GPX format for GPS devices
  Future<String> exportToGPX(Trip trip) async {
    try {
      final buffer = StringBuffer();
      
      // GPX header
      buffer.writeln('<?xml version="1.0" encoding="UTF-8"?>');
      buffer.writeln('<gpx version="1.1" creator="Truck Tracker" xmlns="http://www.topografix.com/GPX/1/1">');
      
      // Metadata
      buffer.writeln('  <metadata>');
      buffer.writeln('    <name>Trip ${trip.id}</name>');
      buffer.writeln('    <desc>');
      buffer.writeln('      Truck ID: ${trip.truckId}');
      buffer.writeln('      License Plate: ${trip.licensePlate}');
      if (trip.driverName != null) buffer.writeln('      Driver: ${trip.driverName}');
      if (trip.notes != null) buffer.writeln('      Notes: ${trip.notes}');
      buffer.writeln('      Start Time: ${_formatDateTime(trip.startTime)}');
      if (trip.endTime != null) buffer.writeln('      End Time: ${_formatDateTime(trip.endTime!)}');
      buffer.writeln('      Duration: ${trip.formattedDuration}');
      buffer.writeln('      Distance: ${trip.formattedDistance}');
      buffer.writeln('      Total Points: ${trip.totalLocations}');
      buffer.writeln('    </desc>');
      buffer.writeln('    <time>${trip.startTime.toIso8601String()}</time>');
      buffer.writeln('  </metadata>');
      
      // Track
      buffer.writeln('  <trk>');
      buffer.writeln('    <name>Trip ${trip.id}</name>');
      buffer.writeln('    <desc>Complete route from start to end</desc>');
      buffer.writeln('    <trkseg>');
      
      // Add start location if available
      if (trip.startLocation != null) {
        buffer.writeln('      <trkpt lat="${trip.startLocation!.lat}" lon="${trip.startLocation!.lng}">');
        buffer.writeln('        <time>${trip.startLocation!.timestamp.toIso8601String()}</time>');
        if (trip.startLocation!.altitude != null) {
          buffer.writeln('        <ele>${trip.startLocation!.altitude}</ele>');
        }
        if (trip.startLocation!.speed != null) {
          buffer.writeln('        <speed>${trip.startLocation!.speed}</speed>');
        }
        buffer.writeln('        <extensions>');
        buffer.writeln('          <accuracy>${trip.startLocation!.accuracy ?? 0}</accuracy>');
        buffer.writeln('        </extensions>');
        buffer.writeln('      </trkpt>');
      }
      
      // Add all route points
      for (final location in trip.locations) {
        buffer.writeln('      <trkpt lat="${location.lat}" lon="${location.lng}">');
        buffer.writeln('        <time>${location.timestamp.toIso8601String()}</time>');
        if (location.altitude != null) {
          buffer.writeln('        <ele>${location.altitude}</ele>');
        }
        if (location.speed != null) {
          buffer.writeln('        <speed>${location.speed}</speed>');
        }
        buffer.writeln('        <extensions>');
        buffer.writeln('          <accuracy>${location.accuracy ?? 0}</accuracy>');
        buffer.writeln('        </extensions>');
        buffer.writeln('      </trkpt>');
      }
      
      // Add end location if available
      if (trip.endLocation != null) {
        buffer.writeln('      <trkpt lat="${trip.endLocation!.lat}" lon="${trip.endLocation!.lng}">');
        buffer.writeln('        <time>${trip.endLocation!.timestamp.toIso8601String()}</time>');
        if (trip.endLocation!.altitude != null) {
          buffer.writeln('        <ele>${trip.endLocation!.altitude}</ele>');
        }
        if (trip.endLocation!.speed != null) {
          buffer.writeln('        <speed>${trip.endLocation!.speed}</speed>');
        }
        buffer.writeln('        <extensions>');
        buffer.writeln('          <accuracy>${trip.endLocation!.accuracy ?? 0}</accuracy>');
        buffer.writeln('        </extensions>');
        buffer.writeln('      </trkpt>');
      }
      
      buffer.writeln('    </trkseg>');
      buffer.writeln('  </trk>');
      
      // Waypoints for start and end
      if (trip.startLocation != null) {
        buffer.writeln('  <wpt lat="${trip.startLocation!.lat}" lon="${trip.startLocation!.lng}">');
        buffer.writeln('    <name>Start</name>');
        buffer.writeln('    <desc>Trip started here at ${_formatDateTime(trip.startTime)}</desc>');
        buffer.writeln('    <time>${trip.startLocation!.timestamp.toIso8601String()}</time>');
        buffer.writeln('  </wpt>');
      }
      
      if (trip.endLocation != null) {
        buffer.writeln('  <wpt lat="${trip.endLocation!.lat}" lon="${trip.endLocation!.lng}">');
        buffer.writeln('    <name>End</name>');
        buffer.writeln('    <desc>Trip ended here at ${_formatDateTime(trip.endTime!)}</desc>');
        buffer.writeln('    <time>${trip.endLocation!.timestamp.toIso8601String()}</time>');
        buffer.writeln('  </wpt>');
      }
      
      buffer.writeln('</gpx>');
      
      return buffer.toString();
    } catch (e) {
      throw Exception('Failed to generate GPX: $e');
    }
  }

  // Save file to device and share
  Future<void> saveAndShare(String content, String filename, String format) async {
    try {
      // Get temporary directory
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/$filename');
      
      // Write content to file
      await file.writeAsString(content);
      
      // Share file
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Trip exported to $format format',
        subject: 'Truck Trip Export',
      );
      
      print('✅ File exported and shared successfully: ${file.path}');
    } catch (e) {
      throw Exception('Failed to save and share file: $e');
    }
  }

  // Export trip to both formats
  Future<void> exportTrip(Trip trip, {bool exportKML = true, bool exportGPX = true}) async {
    try {
      if (exportKML) {
        final kmlContent = await exportToKML(trip);
        final kmlFilename = 'trip_${trip.id}_${DateTime.now().millisecondsSinceEpoch}.kml';
        await saveAndShare(kmlContent, kmlFilename, 'KML');
      }
      
      if (exportGPX) {
        final gpxContent = await exportToGPX(trip);
        final gpxFilename = 'trip_${trip.id}_${DateTime.now().millisecondsSinceEpoch}.gpx';
        await saveAndShare(gpxContent, gpxFilename, 'GPX');
      }
    } catch (e) {
      throw Exception('Export failed: $e');
    }
  }

  // Format datetime for display
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/'
           '${dateTime.month.toString().padLeft(2, '0')}/'
           '${dateTime.year} '
           '${dateTime.hour.toString().padLeft(2, '0')}:'
           '${dateTime.minute.toString().padLeft(2, '0')}:'
           '${dateTime.second.toString().padLeft(2, '0')}';
  }

  // Validate trip data for export
  bool validateTripForExport(Trip trip) {
    if (trip.locations.isEmpty) {
      print('❌ Trip has no location data');
      return false;
    }
    
    if (!trip.hasValidGPSData) {
      print('❌ Trip has invalid GPS data');
      return false;
    }
    
    if (trip.distance == null || trip.distance! <= 0) {
      print('❌ Trip has no valid distance');
      return false;
    }
    
    print('✅ Trip validated for export');
    return true;
  }

  // Get export statistics
  Map<String, dynamic> getExportStats(Trip trip) {
    return {
      'tripId': trip.id,
      'totalPoints': trip.totalLocations,
      'distance': trip.formattedDistance,
      'duration': trip.formattedDuration,
      'startLocation': trip.startLocation?.formattedCoordinates,
      'endLocation': trip.endLocation?.formattedCoordinates,
      'hasValidGPS': trip.hasValidGPSData,
      'canExport': validateTripForExport(trip),
    };
  }
}
