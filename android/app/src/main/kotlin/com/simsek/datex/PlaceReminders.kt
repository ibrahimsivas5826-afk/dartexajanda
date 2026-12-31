package com.simsek.datex

import android.Manifest
import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.Notification
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingEvent
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import org.json.JSONArray
import org.json.JSONObject

/**
 * Yere göre hatırlatma. Alanları telefona tanıtır, girince/çıkınca bildirimi gösterir.
 *
 * Kayıtların asıl sahibi Dart tarafıdır (place_store.dart); buraya yalnızca o an gereken
 * alan ve görevlerin kopyası gelir. Uygulama kapalıyken de bu kopyayla çalışır.
 * Konum telefondan dışarı gönderilmez ve geçmişi tutulmaz.
 */
object PlaceEngine {
    private const val TAG = "DartexYer"
    private const val NOTIFICATION_TAG = "yer"
    private const val COOLDOWN_MS = 10 * 60 * 1000L
    private const val RETRY_MS = 30 * 60 * 1000L
    private const val SNOOZE_MS = 10 * 60 * 1000L

    const val ACTION_TRANSITION = "com.simsek.datex.YER_GECIS"
    const val ACTION_DONE = "com.simsek.datex.YER_TAMAM"
    const val ACTION_SNOOZE = "com.simsek.datex.YER_ERTELE"
    const val ACTION_SHOW = "com.simsek.datex.YER_GOSTER"
    const val ACTION_RETRY = "com.simsek.datex.YER_TEKRAR"
    const val EXTRA_TASK = "task"
    const val EXTRA_OPEN = "openPlaces"

    /** Uygulama açıksa ekranı tazelemek için MainActivity ayarlar. */
    var onChange: (() -> Unit)? = null

    private fun prefs(c: Context): SharedPreferences =
        c.getSharedPreferences("dartex_places", Context.MODE_PRIVATE)

    private fun config(c: Context) = JSONObject(prefs(c).getString("config", "{}") ?: "{}")
    private fun registered(c: Context) = JSONObject(prefs(c).getString("registered", "{}") ?: "{}")

    private fun list(o: JSONObject, key: String): List<JSONObject> {
        val a = o.optJSONArray(key) ?: return emptyList()
        return (0 until a.length()).map { a.getJSONObject(it) }
    }

    // ==================== DURUM ====================

    private fun granted(c: Context, p: String) =
        ContextCompat.checkSelfPermission(c, p) == PackageManager.PERMISSION_GRANTED

    fun hasFine(c: Context) = granted(c, Manifest.permission.ACCESS_FINE_LOCATION)

    fun hasBackground(c: Context) = hasFine(c) &&
        (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            granted(c, Manifest.permission.ACCESS_BACKGROUND_LOCATION))

    fun locationOn(c: Context): Boolean {
        val m = c.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        return LocationManagerCompat.isLocationEnabled(m)
    }

    fun status(c: Context) = mapOf(
        "fine" to hasFine(c),
        "background" to hasBackground(c),
        "service" to locationOn(c),
        "registered" to registered(c).length(),
    )

    // ==================== KURMA ====================

    /** Dart'tan gelen son hâli saklar ve alanları telefona tanıtır. */
    fun sync(c: Context, json: String, force: Boolean, done: (String) -> Unit) {
        prefs(c).edit().putString("config", json).apply()
        register(c, force, done)
    }

    @SuppressLint("MissingPermission")
    fun register(c: Context, force: Boolean, done: (String) -> Unit) {
        val p = prefs(c)
        val places = list(config(c), "places")
        val old = registered(c)
        val now = JSONObject()
        for (x in places) {
            now.put(
                x.getLong("id").toString(),
                "${x.getDouble("lat")},${x.getDouble("lng")},${x.getDouble("r")}"
            )
        }

        val edit = p.edit()
        val gone = old.keys().asSequence().filter { !now.has(it) }.toList()
        // Silinen ya da yeri değişen alan için "içerde / dışarda" bilgisi sıfırlanır.
        for (id in gone) edit.remove("s_$id")
        for (id in now.keys()) {
            if (old.optString(id) != now.getString(id)) edit.remove("s_$id")
        }
        edit.apply()

        val client = LocationServices.getGeofencingClient(c)
        if (gone.isNotEmpty()) client.removeGeofences(gone)
        if (places.isEmpty()) {
            p.edit().putString("registered", "{}").apply()
            cancelRetry(c)
            done("ok")
            return
        }
        if (!hasBackground(c)) {
            done("no_permission")
            return
        }
        if (!force && old.toString() == now.toString()) {
            done("ok")
            return
        }

        val fences = places.map {
            Geofence.Builder()
                .setRequestId(it.getLong("id").toString())
                .setCircularRegion(it.getDouble("lat"), it.getDouble("lng"), it.getDouble("r").toFloat())
                .setExpirationDuration(Geofence.NEVER_EXPIRE)
                .setTransitionTypes(Geofence.GEOFENCE_TRANSITION_ENTER or Geofence.GEOFENCE_TRANSITION_EXIT)
                .build()
        }
        // İlk durum da istenir: önceki durumla karşılaştırıldığı için kaçan bir varış yakalanır,
        // alan içindeyken kurulan görev ise boşuna çalmaz.
        val request = GeofencingRequest.Builder()
            .setInitialTrigger(
                GeofencingRequest.INITIAL_TRIGGER_ENTER or GeofencingRequest.INITIAL_TRIGGER_EXIT
            )
            .addGeofences(fences)
            .build()
        try {
            client.addGeofences(request, transitionIntent(c))
                .addOnSuccessListener {
                    p.edit().putString("registered", now.toString()).apply()
                    cancelRetry(c)
                    check(c)
                    done("ok")
                }
                .addOnFailureListener {
                    Log.w(TAG, "Alan kurulamadı: $it")
                    p.edit().putString("registered", "{}").apply()
                    scheduleRetry(c)
                    done(if (locationOn(c)) "failed" else "location_off")
                }
        } catch (e: SecurityException) {
            done("no_permission")
        }
    }

    /**
     * Şu anki konuma bakarak alanların durumunu, yalnızca cevap kesinse, günceller.
     * Yeni alan için başlangıç durumunu belirler; telefonun kaçırdığı bir varışı da yakalar.
     */
    fun check(c: Context) {
        val places = list(config(c), "places")
        if (places.isEmpty() || registered(c).length() == 0) return
        current(c, fresh = true) { loc ->
            if (loc == null) return@current
            for (x in places) {
                val d = FloatArray(1)
                Location.distanceBetween(
                    loc.latitude, loc.longitude, x.getDouble("lat"), x.getDouble("lng"), d
                )
                val r = x.getDouble("r")
                val id = x.getLong("id").toString()
                if (d[0] + loc.accuracy < r) moved(c, id, "enter")
                else if (d[0] - loc.accuracy > r) moved(c, id, "exit")
            }
        }
    }

    /** [fresh]: eski bir konumla yetinme (yanlış alarm olmasın). */
    @SuppressLint("MissingPermission")
    fun current(c: Context, fresh: Boolean = false, done: (Location?) -> Unit) {
        if (!hasFine(c)) {
            done(null)
            return
        }
        try {
            val client = LocationServices.getFusedLocationProviderClient(c)
            client.getCurrentLocation(Priority.PRIORITY_HIGH_ACCURACY, null)
                .addOnCompleteListener { t ->
                    val loc = if (t.isSuccessful) t.result else null
                    if (loc != null || fresh) done(loc)
                    else client.lastLocation.addOnCompleteListener { l ->
                        done(if (l.isSuccessful) l.result else null)
                    }
                }
        } catch (e: SecurityException) {
            done(null)
        }
    }

    // ==================== GİRİŞ / ÇIKIŞ ====================

    fun onTransition(c: Context, intent: Intent) {
        val event = GeofencingEvent.fromIntent(intent) ?: return
        if (event.hasError()) {
            // Konum kapatılınca telefon alanları siler; bir süre sonra yeniden kurulur.
            Log.w(TAG, "Alan hatası: ${event.errorCode}")
            prefs(c).edit().putString("registered", "{}").apply()
            scheduleRetry(c)
            return
        }
        val state = when (event.geofenceTransition) {
            Geofence.GEOFENCE_TRANSITION_ENTER -> "enter"
            Geofence.GEOFENCE_TRANSITION_EXIT -> "exit"
            else -> return
        }
        for (g in event.triggeringGeofences.orEmpty()) moved(c, g.requestId, state)
    }

    private fun moved(c: Context, id: String, state: String) {
        val p = prefs(c)
        val before = p.getString("s_$id", null)
        if (before == state) return
        p.edit().putString("s_$id", state).apply()
        if (before == null) return // İlk bilgi: yalnızca başlangıç durumu.

        // Alanın kenarında gidip gelirken üst üste çalmasın.
        val now = System.currentTimeMillis()
        val key = "t_${id}_$state"
        if (now - p.getLong(key, 0L) in 0 until COOLDOWN_MS) return
        p.edit().putLong(key, now).apply()

        val cfg = config(c)
        val all = list(cfg, "tasks")
        val due = all.filter { it.getLong("place").toString() == id && it.getString("on") == state }
        if (due.isEmpty()) return
        // Aynı anda birden çok görev varsa yalnızca biri ses çıkarır.
        due.sortedByDescending { it.optBoolean("alarm") }
            .forEachIndexed { i, t -> show(c, t, silent = i > 0) }

        val fired = JSONObject(p.getString("fired", "{}") ?: "{}")
        due.forEach { fired.put(it.getLong("id").toString(), now) }
        val rest = JSONArray()
        all.filter { t -> !(t.optBoolean("once") && due.any { it.getLong("id") == t.getLong("id") }) }
            .forEach { rest.put(it) }
        cfg.put("tasks", rest)
        p.edit().putString("fired", fired.toString()).putString("config", cfg.toString()).apply()
        onChange?.invoke()
    }

    /** Uygulama kapalıyken olanları Dart'a verir ve sıfırlar. */
    fun takeEvents(c: Context): String {
        val p = prefs(c)
        val out = JSONObject()
            .put("fired", JSONObject(p.getString("fired", "{}") ?: "{}"))
            .put("done", JSONArray(p.getString("done", "[]") ?: "[]"))
        p.edit().remove("fired").remove("done").apply()
        return out.toString()
    }

    // ==================== BİLDİRİM ====================

    private fun flags(mutable: Boolean = false): Int {
        val m = when {
            !mutable -> PendingIntent.FLAG_IMMUTABLE
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> PendingIntent.FLAG_MUTABLE
            else -> 0
        }
        return PendingIntent.FLAG_UPDATE_CURRENT or m
    }

    private fun transitionIntent(c: Context): PendingIntent = PendingIntent.getBroadcast(
        c, 1, Intent(c, PlaceReceiver::class.java).setAction(ACTION_TRANSITION), flags(mutable = true)
    )

    private fun action(c: Context, action: String, task: JSONObject): PendingIntent =
        PendingIntent.getBroadcast(
            c, task.getLong("id").toInt(),
            Intent(c, PlaceReceiver::class.java).setAction(action).putExtra(EXTRA_TASK, task.toString()),
            flags()
        )

    @SuppressLint("MissingPermission")
    fun show(c: Context, task: JSONObject, silent: Boolean = false) {
        val texts = config(c).optJSONObject("texts") ?: JSONObject()
        val alarm = task.optBoolean("alarm") && !silent
        val id = task.getLong("id").toInt()
        val body = task.optString("body")
        val open = PendingIntent.getActivity(
            c, 2,
            Intent(c, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                .putExtra(EXTRA_OPEN, true),
            flags()
        )
        val n = NotificationCompat.Builder(c, if (alarm) "datex_alarm_v1" else "datex_alerts_v1")
            .setSmallIcon(R.drawable.ic_stat_dartex)
            .setColor(0xFF6C63FF.toInt())
            .setContentTitle(task.optString("title"))
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .setCategory(
                if (alarm) NotificationCompat.CATEGORY_ALARM else NotificationCompat.CATEGORY_REMINDER
            )
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setSilent(silent)
            .setAutoCancel(true)
            .setContentIntent(open)
            .addAction(0, texts.optString("done", "OK"), action(c, ACTION_DONE, task))
            .addAction(0, texts.optString("snooze", "+10"), action(c, ACTION_SNOOZE, task))
            .build()
        // Bakılana kadar ses tekrar eder.
        if (alarm) n.flags = n.flags or Notification.FLAG_INSISTENT
        NotificationManagerCompat.from(c).notify(NOTIFICATION_TAG, id, n)
    }

    fun dismiss(c: Context, id: Int) = NotificationManagerCompat.from(c).cancel(NOTIFICATION_TAG, id)

    fun markDone(c: Context, task: JSONObject) {
        dismiss(c, task.getLong("id").toInt())
        val p = prefs(c)
        val done = JSONArray(p.getString("done", "[]") ?: "[]").put(task.getLong("id"))
        p.edit().putString("done", done.toString()).apply()
        onChange?.invoke()
    }

    fun snooze(c: Context, task: JSONObject) {
        dismiss(c, task.getLong("id").toInt())
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val at = System.currentTimeMillis() + SNOOZE_MS
        val pi = action(c, ACTION_SHOW, task)
        try {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } catch (e: SecurityException) {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    /** Silinen ya da tamamlanan görevin bekleyen ertelemesini ve bildirimini kaldırır. */
    fun cancelTask(c: Context, id: Int) {
        dismiss(c, id)
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.cancel(action(c, ACTION_SHOW, JSONObject().put("id", id)))
    }

    // ==================== YENİDEN DENEME ====================

    private fun retryIntent(c: Context) = PendingIntent.getBroadcast(
        c, 3, Intent(c, PlaceReceiver::class.java).setAction(ACTION_RETRY), flags()
    )

    private fun scheduleRetry(c: Context) {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + RETRY_MS, retryIntent(c)
        )
    }

    private fun cancelRetry(c: Context) {
        (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(retryIntent(c))
    }
}

/** Alan geçişleri ve bildirim düğmeleri. Uygulama kapalıyken de çalışır. */
class PlaceReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            val task = intent.getStringExtra(PlaceEngine.EXTRA_TASK)?.let { JSONObject(it) }
            when (intent.action) {
                PlaceEngine.ACTION_TRANSITION -> PlaceEngine.onTransition(context, intent)
                PlaceEngine.ACTION_DONE -> task?.let { PlaceEngine.markDone(context, it) }
                PlaceEngine.ACTION_SNOOZE -> task?.let { PlaceEngine.snooze(context, it) }
                PlaceEngine.ACTION_SHOW -> task?.let { PlaceEngine.show(context, it) }
                PlaceEngine.ACTION_RETRY -> register(context)
            }
        } catch (e: Exception) {
            Log.e("DartexYer", "Alıcı hatası", e)
        }
    }

    private fun register(context: Context) {
        val pending = goAsync()
        PlaceEngine.register(context.applicationContext, true) { pending.finish() }
    }
}

/** Telefon yeniden başlayınca ya da uygulama güncellenince alanlar yeniden tanıtılır. */
class PlaceBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_MY_PACKAGE_REPLACED
        ) return
        val pending = goAsync()
        try {
            PlaceEngine.register(context.applicationContext, true) { pending.finish() }
        } catch (e: Exception) {
            Log.e("DartexYer", "Açılışta kurulamadı", e)
            pending.finish()
        }
    }
}
