package com.simsek.datex

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterFragmentActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.simsek.datex/device")
            .setMethodCallHandler { call, result ->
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
                    else -> result.notImplemented()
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
