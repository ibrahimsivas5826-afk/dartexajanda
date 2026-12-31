package com.simsek.datex

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.IBinder

/** Sanal telefonda Wi-Fi/baz istasyonu olmadığı için GPS'i açık tutar (yalnızca deneme). */
class DebugGps : Service() {
    private val listener = LocationListener { }

    override fun onBind(intent: Intent?): IBinder? = null

    @SuppressLint("MissingPermission")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return START_NOT_STICKY
        getSystemService(NotificationManager::class.java)
            .createNotificationChannel(NotificationChannel("gps", "gps", NotificationManager.IMPORTANCE_MIN))
        startForeground(
            77,
            Notification.Builder(this, "gps").setSmallIcon(R.drawable.ic_stat_dartex)
                .setContentTitle("GPS deneme").build()
        )
        (getSystemService(LOCATION_SERVICE) as LocationManager)
            .requestLocationUpdates(LocationManager.GPS_PROVIDER, 1000L, 0f, listener)
        return START_STICKY
    }
}
