import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/trip.dart';
import 'export_service.dart';

class ShareService {
  static final ShareService _instance = ShareService._internal();
  factory ShareService() => _instance;
  ShareService._internal();

  final ExportService _exportService = ExportService();

  // Share trip data as GPX file
  Future<void> shareAsGPX(Trip trip) async {
    try {
      await _exportService.exportTrip(trip, exportKML: false, exportGPX: true);
    } catch (e) {
      print('❌ Error sharing GPX: $e');
      rethrow;
    }
  }

  // Share trip data as KML file
  Future<void> shareAsKML(Trip trip) async {
    try {
      await _exportService.exportTrip(trip, exportKML: true, exportGPX: false);
    } catch (e) {
      print('❌ Error sharing KML: $e');
      rethrow;
    }
  }

  // Share trip data as both GPX and KML files
  Future<void> shareAsBoth(Trip trip) async {
    try {
      await _exportService.exportTrip(trip, exportKML: true, exportGPX: true);
    } catch (e) {
      print('❌ Error sharing both formats: $e');
      rethrow;
    }
  }

  // Share trip summary as text
  Future<void> shareTripSummary(Trip trip) async {
    try {
      final summary = _buildTripSummary(trip);
      
      await Share.share(
        summary,
        subject: 'Trip Summary - ${trip.licensePlate}',
      );
      
      print('✅ Trip summary shared successfully');
    } catch (e) {
      print('❌ Error sharing trip summary: $e');
      rethrow;
    }
  }

  // Build trip summary text
  String _buildTripSummary(Trip trip) {
    final buffer = StringBuffer();
    
    buffer.writeln('🚛 TRIP SUMMARY');
    buffer.writeln('===============');
    buffer.writeln('Truck ID: ${trip.truckId}');
    buffer.writeln('License Plate: ${trip.licensePlate}');
    if (trip.driverName != null) buffer.writeln('Driver: ${trip.driverName}');
    if (trip.notes != null) buffer.writeln('Notes: ${trip.notes}');
    buffer.writeln('Start Time: ${_formatDateTime(trip.startTime)}');
    if (trip.endTime != null) buffer.writeln('End Time: ${_formatDateTime(trip.endTime!)}');
    buffer.writeln('Duration: ${trip.formattedDuration}');
    buffer.writeln('Distance: ${trip.formattedDistance}');
    buffer.writeln('Total GPS Points: ${trip.totalLocations}');
    buffer.writeln('Average Speed: ${trip.formattedAverageSpeed}');
    
    if (trip.startLocation != null) {
      buffer.writeln('Start Location: ${trip.startLocation!.formattedCoordinates}');
    }
    if (trip.endLocation != null) {
      buffer.writeln('End Location: ${trip.endLocation!.formattedCoordinates}');
    }
    
    return buffer.toString();
  }

  // Format datetime helper
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day.toString().padLeft(2, '0')}/'
           '${dateTime.month.toString().padLeft(2, '0')}/'
           '${dateTime.year} '
           '${dateTime.hour.toString().padLeft(2, '0')}:'
           '${dateTime.minute.toString().padLeft(2, '0')}';
  }
}
