package com.simsek.datex

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.location.Address
import android.location.Geocoder
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import java.util.TimeZone
import kotlin.concurrent.thread

class MainActivity : FlutterFragmentActivity() {

    private var channel: MethodChannel? = null
    private var openPlaces = false

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (intent.getBooleanExtra(PlaceEngine.EXTRA_OPEN, false)) {
            openPlaces = true
            channel?.invokeMethod("openPlaces", null)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        PlaceEngine.onChange = null
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (intent?.getBooleanExtra(PlaceEngine.EXTRA_OPEN, false) == true) openPlaces = true
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.simsek.datex/device")
        channel = ch
        PlaceEngine.onChange = { channel?.invokeMethod("placesChanged", null) }
        ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "timeZone" -> result.success(TimeZone.getDefault().id)
                    "isSamsung" -> result.success(isSamsung())
                    "backgroundRestricted" -> {
                        val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                        result.success(
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && am.isBackgroundRestricted
                        )
                    }
                    "batteryUnrestricted" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "openNotificationSettings" -> result.success(openFirst(notificationIntents()))
                    "openBatterySettings" -> result.success(openFirst(batteryIntents()))
                    "placeSync" -> PlaceEngine.sync(
                        applicationContext,
                        call.argument<String>("config") ?: "{}",
                        call.argument<Boolean>("force") ?: false
                    ) { result.success(it) }
                    "placeEvents" -> result.success(PlaceEngine.takeEvents(applicationContext))
                    "placeCheck" -> {
                        PlaceEngine.check(applicationContext)
                        result.success(null)
                    }
                    "placeStatus" -> result.success(PlaceEngine.status(applicationContext))
                    "placeCancel" -> {
                        PlaceEngine.cancelTask(applicationContext, call.argument<Int>("id") ?: 0)
                        result.success(null)
                    }
                    "placeOpened" -> {
                        result.success(openPlaces)
                        openPlaces = false
                    }
                    "currentLocation" -> PlaceEngine.current(applicationContext) { loc ->
                        result.success(loc?.let { listOf(it.latitude, it.longitude) })
                    }
                    "searchAddress" -> searchAddress(call.argument<String>("q") ?: "", result)
                    "openLocationSettings" -> result.success(
                        openFirst(listOf(Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS), appDetails()))
                    )
                    "openAppSettings" -> result.success(openFirst(listOf(appDetails())))
                    else -> result.notImplemented()
                }
            }
    }

    /** Telefonun kendi adres arama hizmeti; ayrı anahtar ya da ücret gerektirmez. */
    private fun searchAddress(q: String, result: MethodChannel.Result) {
        thread {
            val found: List<Address>? = try {
                @Suppress("DEPRECATION")
                Geocoder(applicationContext, Locale.getDefault()).getFromLocationName(q, 5) ?: emptyList()
            } catch (_: Exception) {
                null
            }
            runOnUiThread {
                if (found == null) {
                    result.error("offline", null, null)
                } else {
                    result.success(found.filter { it.hasLatitude() && it.hasLongitude() }.map {
                        mapOf(
                            "name" to (it.getAddressLine(0) ?: it.featureName ?: q),
                            "lat" to it.latitude,
                            "lng" to it.longitude,
                        )
                    })
                }
            }
        }
    }

    private fun isSamsung() = Build.MANUFACTURER.equals("samsung", ignoreCase = true)

    private fun appDetails() = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.fromParts("package", packageName, null)
    )

    private fun notificationIntents(): List<Intent> {
        val list = mutableListOf<Intent>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            list.add(
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            )
        }
        list.add(appDetails())
        return list
    }

    private fun batteryIntents(): List<Intent> {
        val list = mutableListOf<Intent>()
        if (isSamsung()) {
            // Samsung'un belgelediği adres: "Hiçbir zaman uyku moduna geçmeyen uygulamalar" listesi
            list.add(
                Intent("com.samsung.android.sm.ACTION_OPEN_CHECKABLE_LISTACTIVITY")
                    .setPackage("com.samsung.android.lool")
                    .putExtra("activity_type", 2)
            )
        }
        list.add(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        list.add(appDetails())
        return list
    }

    /** Listedeki ilk açılabilen ayar ekranını açar. */
    private fun openFirst(intents: List<Intent>): Boolean {
        for (intent in intents) {
            try {
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // Bu telefonda yok; sıradakini dene.
            }
        }
        return false
    }
}
