package earth.nanjil.app

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequest
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.TimeUnit

/** Alerts on this phone. The phone looks for new ones about every 15 minutes, even when the app is closed. */
class Alerts(private val context: Context) {
    val kept = context.getSharedPreferences("alerts", Context.MODE_PRIVATE)!!
    private val work get() = WorkManager.getInstance(context)
    private val online = Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()

    val allowed get() = NotificationManagerCompat.from(context).areNotificationsEnabled()
    val key get() = kept.getString("key", "")!!

    fun state(activity: Activity): String = when {
        allowed -> if (kept.getBoolean("wanted", false)) "on" else "off"
        onlySettings(activity) -> "blocked"
        else -> "off"
    }

    /** After a second no, Android stops showing its question. */
    fun onlySettings(activity: Activity): Boolean = Build.VERSION.SDK_INT < 33 ||
        activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED ||
        kept.getBoolean("answered", false) && !activity.shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)

    fun firstAsk(): Boolean = !kept.getBoolean("asked", false).also { if (!it) kept.edit().putBoolean("asked", true).apply() }

    fun start() {
        kept.edit().putBoolean("wanted", true).apply()
        val every = PeriodicWorkRequest.Builder(AlertWorker::class.java, 15, TimeUnit.MINUTES).setConstraints(online).build()
        work.enqueueUniquePeriodicWork("alerts", ExistingPeriodicWorkPolicy.KEEP, every)
    }

    fun stop(): String = key.also {
        kept.edit().remove("key").remove("after").putBoolean("wanted", false).apply()
        work.cancelUniqueWork("alerts")
        NotificationManagerCompat.from(context).cancelAll()
    }

    fun save(key: String, server: String, now: String) {
        val edit = kept.edit().putString("key", key).putString("server", server)
        if (key != this.key) edit.putString("after", now)
        edit.commit()
        start()
    }

    fun checkNow() {
        val once = OneTimeWorkRequest.Builder(AlertWorker::class.java).setConstraints(online).build()
        work.enqueueUniqueWork("alerts-now", ExistingWorkPolicy.REPLACE, once)
    }

    /** The switch works by itself once notifications are allowed there. */
    fun openSettings(activity: Activity) {
        start()
        val screen = if (Build.VERSION.SDK_INT >= 26) Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
        else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null))
        activity.startActivity(screen)
    }

    fun show(id: String, title: String, body: String, page: String) {
        if (Build.VERSION.SDK_INT >= 26) {
            context.getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel("alerts", "Alerts", NotificationManager.IMPORTANCE_HIGH))
        }
        val open = Intent(context, MainActivity::class.java).setAction("earth.nanjil.app.ALERT").putExtra("page", page)
            .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val tap = PendingIntent.getActivity(context, id.hashCode(), open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val note = NotificationCompat.Builder(context, "alerts").setSmallIcon(R.drawable.ic_alert).setColor(0xFFB4562A.toInt())
            .setContentTitle(title).setContentText(body).setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH).setAutoCancel(true).setContentIntent(tap).build()
        try {
            NotificationManagerCompat.from(context).notify(id.hashCode(), note)
        } catch (e: SecurityException) {
            // Permission was taken back a moment ago.
        }
    }
}

/** Asks the server what this phone has not been told yet. */
class AlertWorker(context: Context, settings: WorkerParameters) : Worker(context, settings) {
    override fun doWork(): Result {
        val alerts = Alerts(applicationContext)
        val kept = alerts.kept
        val key = alerts.key
        if (key.isEmpty() || !alerts.allowed) return Result.success()
        try {
            val after = Uri.encode(kept.getString("after", ""))
            val call = URL("${kept.getString("server", "")}/push/phones/alerts?after=$after").openConnection() as HttpURLConnection
            // The server may need a minute to wake up.
            call.connectTimeout = 30_000
            call.readTimeout = 90_000
            call.setRequestProperty("X-Phone-Key", key)
            try {
                if (call.responseCode == 401) {
                    // A new key comes when the app opens next.
                    if (alerts.key == key) kept.edit().remove("key").apply()
                    return Result.success()
                }
                if (call.responseCode != 200) return Result.success()
                val answer = JSONObject(call.inputStream.bufferedReader().readText())
                if (alerts.key != key) return Result.success()
                val seen = kept.getString("seen", "")!!.split(",").toMutableList()
                val items = answer.getJSONArray("items")
                for (i in items.length() - 1 downTo 0) {
                    val item = items.getJSONObject(i)
                    val id = item.getString("id")
                    if (id in seen) continue
                    alerts.show(id, item.getString("title"), item.getString("body"), item.getString("go"))
                    seen.add(id)
                }
                kept.edit().putString("after", answer.getString("now")).putString("seen", seen.takeLast(60).joinToString(",")).apply()
            } finally {
                call.disconnect()
            }
        } catch (e: Exception) {
            // No connection. The next look is in about 15 minutes.
        }
        return Result.success()
    }
}
