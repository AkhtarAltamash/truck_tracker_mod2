package com.example.truck_tracker

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel
import android.content.Intent
import android.content.ComponentName
import android.content.Context
import android.content.IntentFilter
import android.content.ServiceConnection
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import androidx.core.app.NotificationManagerCompat

class MainActivity: FlutterActivity() {
    private val CHANNEL = "truck_tracker/location_service"
    private val EVENT_CHANNEL = "truck_tracker/location_events"
    private var locationTrackingService: LocationTrackingService? = null
    private var eventSink: EventChannel.EventSink? = null
    private var isBound = false
    
    private val connection = object : ServiceConnection {
        override fun onServiceConnected(className: ComponentName, service: IBinder) {
            val binder = service as LocationTrackingService.LocationBinder
            locationTrackingService = binder.getService()
            isBound = true
        }
        
        override fun onServiceDisconnected(arg0: ComponentName) {
            locationTrackingService = null
            isBound = false
        }
    }
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Method channel for service control
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startTracking" -> {
                    val tripId = call.argument<String>("trip_id")
                    val truckId = call.argument<String>("truck_id")
                    val licensePlate = call.argument<String>("license_plate")
                    
                    startLocationTrackingService(tripId, truckId, licensePlate)
                    result.success(true)
                }
                "stopTracking" -> {
                    stopLocationTrackingService { locations ->
                        result.success(locations)
                    }
                }
                "isServiceRunning" -> {
                    result.success(isLocationServiceRunning())
                }
                "getServiceStatus" -> {
                    result.success(getLocationServiceStatus())
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Event channel for location updates
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }
                
                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            }
        )
    }
    
    private fun startLocationTrackingService(tripId: String?, truckId: String?, licensePlate: String?) {
        val intent = Intent(this, LocationTrackingService::class.java).apply {
            action = "START_TRACKING"
            putExtra("trip_id", tripId)
            putExtra("truck_id", truckId)
            putExtra("license_plate", licensePlate)
        }
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
        
        // Bind to the service to get location updates
        bindService(intent, connection, Context.BIND_AUTO_CREATE)
    }
    
    private fun stopLocationTrackingService(callback: (List<Map<String, Any>>) -> Unit) {
        if (isBound && locationTrackingService != null) {
            val locations = locationTrackingService!!.stopTracking()
            val locationMaps = locations.map { location ->
                mapOf(
                    "latitude" to location.latitude,
                    "longitude" to location.longitude,
                    "timestamp" to location.timestamp,
                    "speed" to location.speed,
                    "altitude" to location.altitude,
                    "accuracy" to location.accuracy
                )
            }
            callback(locationMaps)
            
            // Unbind from service
            unbindService(connection)
            isBound = false
            locationTrackingService = null
        } else {
            // If service is not bound, just stop it
            val intent = Intent(this, LocationTrackingService::class.java).apply {
                action = "STOP_TRACKING"
            }
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
            callback(emptyList())
        }
    }
    
    private fun isLocationServiceRunning(): Boolean {
        return isBound && locationTrackingService != null
    }
    
    private fun getLocationServiceStatus(): Map<String, Any>? {
        return if (isBound && locationTrackingService != null) {
            val status = locationTrackingService!!.getCurrentStatus()
            mapOf(
                "isTracking" to status.isTracking,
                "tripId" to (status.tripId ?: ""),
                "truckId" to (status.truckId ?: ""),
                "licensePlate" to (status.licensePlate ?: ""),
                "startTime" to status.startTime,
                "locationCount" to status.locationCount
            )
        } else {
            null
        }
    }
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Request notification permission for Android 13+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (!NotificationManagerCompat.from(this).areNotificationsEnabled()) {
                // You might want to show a dialog asking user to enable notifications
            }
        }
    }
    
    override fun onDestroy() {
        super.onDestroy()
        // Clean up service connection
        if (isBound) {
            unbindService(connection)
            isBound = false
        }
        locationTrackingService = null
    }
}
