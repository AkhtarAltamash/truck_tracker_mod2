package com.example.truck_tracker

import android.app.*
import android.content.Intent
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Binder
import android.os.Bundle
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import java.util.*

class LocationTrackingService : Service(), LocationListener {
    
    companion object {
        private const val NOTIFICATION_ID = 1001
        private const val CHANNEL_ID = "truck_tracking_channel"
        private const val CHANNEL_NAME = "Truck Tracking"
        private const val LOCATION_UPDATE_INTERVAL = 5000L // 5 seconds
        private const val LOCATION_UPDATE_DISTANCE = 10f // 10 meters
    }
    
    private lateinit var locationManager: LocationManager
    private lateinit var wakeLock: PowerManager.WakeLock
    private val binder = LocationBinder()
    private var isTracking = false
    private var currentTripId: String? = null
    private var truckId: String? = null
    private var licensePlate: String? = null
    private var startTime: Long = 0
    private val locationUpdates = mutableListOf<LocationData>()
    
    inner class LocationBinder : Binder() {
        fun getService(): LocationTrackingService = this@LocationTrackingService
    }
    
    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        locationManager = getSystemService(LOCATION_SERVICE) as LocationManager
        acquireWakeLock()
    }
    
    override fun onBind(intent: Intent): IBinder {
        return binder
    }
    
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "START_TRACKING" -> {
                val tripId = intent.getStringExtra("trip_id")
                val truck = intent.getStringExtra("truck_id")
                val license = intent.getStringExtra("license_plate")
                startTracking(tripId, truck, license)
            }
            "STOP_TRACKING" -> {
                stopTracking()
            }
        }
        return START_STICKY
    }
    
    fun startTracking(tripId: String?, truck: String?, license: String?) {
        if (isTracking) return
        
        currentTripId = tripId
        truckId = truck
        licensePlate = license
        startTime = System.currentTimeMillis()
        isTracking = true
        locationUpdates.clear()
        
        startForeground(NOTIFICATION_ID, createNotification())
        startLocationUpdates()
    }
    
    fun stopTracking(): List<LocationData> {
        if (!isTracking) return emptyList()
        
        isTracking = false
        stopLocationUpdates()
        stopForeground(true)
        
        val finalLocations = locationUpdates.toList()
        locationUpdates.clear()
        
        return finalLocations
    }
    
    private fun startLocationUpdates() {
        try {
            if (checkSelfPermission(android.Manifest.permission.ACCESS_FINE_LOCATION) == 
                android.content.pm.PackageManager.PERMISSION_GRANTED) {
                
                locationManager.requestLocationUpdates(
                    LocationManager.GPS_PROVIDER,
                    LOCATION_UPDATE_INTERVAL,
                    LOCATION_UPDATE_DISTANCE,
                    this
                )
                
                locationManager.requestLocationUpdates(
                    LocationManager.NETWORK_PROVIDER,
                    LOCATION_UPDATE_INTERVAL,
                    LOCATION_UPDATE_DISTANCE,
                    this
                )
            }
        } catch (e: SecurityException) {
            e.printStackTrace()
        }
    }
    
    private fun stopLocationUpdates() {
        try {
            locationManager.removeUpdates(this)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
    
    override fun onLocationChanged(location: Location) {
        if (isTracking) {
            val locationData = LocationData(
                latitude = location.latitude,
                longitude = location.longitude,
                timestamp = System.currentTimeMillis(),
                speed = location.speed,
                altitude = location.altitude,
                accuracy = location.accuracy
            )
            locationUpdates.add(locationData)
            
            // Update notification with current location info
            updateNotification()
        }
    }
    
    override fun onProviderEnabled(provider: String) {}
    override fun onProviderDisabled(provider: String) {}
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
    
    private fun createNotificationChannel() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Truck tracking service"
                setShowBadge(false)
            }
            
            val notificationManager = getSystemService(NotificationManager::class.java)
            notificationManager.createNotificationChannel(channel)
        }
    }
    
    private fun createNotification(): Notification {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        
        val pendingIntent = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Truck Tracking Active")
            .setContentText("Tracking trip: ${currentTripId ?: "Unknown"}")
            .setSmallIcon(android.R.drawable.ic_menu_mylocation)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }
    
    private fun updateNotification() {
        val notification = createNotification()
        val notificationManager = NotificationManagerCompat.from(this)
        try {
            notificationManager.notify(NOTIFICATION_ID, notification)
        } catch (e: SecurityException) {
            e.printStackTrace()
        }
    }
    
    private fun acquireWakeLock() {
        val powerManager = getSystemService(POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "TruckTracker::LocationTrackingWakeLock"
        )
        wakeLock.acquire()
    }
    
    override fun onDestroy() {
        super.onDestroy()
        stopLocationUpdates()
        if (wakeLock.isHeld) {
            wakeLock.release()
        }
    }
    
    fun getCurrentStatus(): TrackingStatus {
        return TrackingStatus(
            isTracking = isTracking,
            tripId = currentTripId,
            truckId = truckId,
            licensePlate = licensePlate,
            startTime = startTime,
            locationCount = locationUpdates.size
        )
    }
    
    fun getLocationUpdates(): List<LocationData> {
        return locationUpdates.toList()
    }
    
    data class LocationData(
        val latitude: Double,
        val longitude: Double,
        val timestamp: Long,
        val speed: Float,
        val altitude: Double,
        val accuracy: Float
    )
    
    data class TrackingStatus(
        val isTracking: Boolean,
        val tripId: String?,
        val truckId: String?,
        val licensePlate: String?,
        val startTime: Long,
        val locationCount: Int
    )
}
