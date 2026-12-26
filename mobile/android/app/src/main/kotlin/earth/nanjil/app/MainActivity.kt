package earth.nanjil.app

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** The few things a browser does for the website and Android must do for the app. */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var firstLink: String? = null
    private var firstAlert: String? = null
    private var asking: MethodChannel.Result? = null
    private val alerts by lazy { Alerts(applicationContext) }

    // Opened documents are kept only until the app starts again.
    private val shared get() = File(cacheDir, "opened")

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState == null) {
            shared.deleteRecursively()
            firstLink = signInLink(intent)
            firstAlert = alertPage(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // Android may have cleared the app from memory, and then nobody listens yet. It asks when it is ready.
        signInLink(intent)?.let { firstLink = it; deliver("link", it) { firstLink = null } }
        alertPage(intent)?.let { firstAlert = it; deliver("alert", it) { firstAlert = null } }
    }

    private fun deliver(what: String, value: String, used: () -> Unit) {
        channel?.invokeMethod(what, value, object : MethodChannel.Result {
            override fun success(result: Any?) { if (result == true) used() }
            override fun error(code: String, message: String?, details: Any?) {}
            override fun notImplemented() {}
        })
    }

    private fun alertPage(intent: Intent?): String? = intent
        // Opening the app again from the recent list is not a new tap.
        ?.takeIf { it.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0 }
        ?.getStringExtra("page")?.takeIf { it.matches(Regex("[a-zA-Z0-9-]{1,80}")) }

    private fun askAlerts(result: MethodChannel.Result) {
        when {
            alerts.allowed -> { alerts.start(); result.success("yes") }
            alerts.onlySettings(this) || Build.VERSION.SDK_INT < 33 -> result.success("settings")
            asking != null -> result.success("no")
            else -> { asking = result; requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), ASK) }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != ASK) return
        val yes = grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
        // Empty means the question was closed without an answer.
        if (grantResults.isNotEmpty()) alerts.kept.edit().putBoolean("answered", true).apply()
        if (yes) alerts.start()
        asking?.success(if (yes) "yes" else "no")
        asking = null
    }

    private fun signInLink(intent: Intent?): String? = intent?.dataString?.takeIf { it.startsWith("naanjil://signin") }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "naanjil/tools").apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "firstLink" -> { result.success(firstLink); firstLink = null }
                        "firstAlert" -> { result.success(firstAlert); firstAlert = null }
                        "alertState" -> result.success(alerts.state(this@MainActivity))
                        "firstAsk" -> result.success(alerts.firstAsk())
                        "askAlerts" -> askAlerts(result)
                        "phoneKey" -> result.success(alerts.key)
                        "savePhone" -> { alerts.save(call.argument<String>("key")!!, call.argument<String>("server")!!, call.argument<String>("now")!!); result.success(true) }
                        "stopAlerts" -> result.success(alerts.stop())
                        "checkAlerts" -> { alerts.checkNow(); result.success(true) }
                        "alertSettings" -> { alerts.openSettings(this@MainActivity); result.success(true) }
                        "share" -> { share(call.argument<String>("text")!!); result.success(true) }
                        "open" -> { open(call.argument("bytes")!!, call.argument("mime")!!, call.argument("name")!!); result.success(true) }
                        "save" -> { save(call.argument("bytes")!!, call.argument("mime")!!, call.argument("name")!!); result.success(true) }
                        else -> result.notImplemented()
                    }
                } catch (e: ActivityNotFoundException) {
                    result.success(false)
                } catch (e: Exception) {
                    result.error("failed", e.message, null)
                }
            }
        }
    }

    private fun share(text: String) {
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        startActivity(Intent.createChooser(send, null))
    }

    private fun open(bytes: ByteArray, mime: String, name: String) {
        shared.mkdirs()
        val file = File(shared, File(name).name).apply { writeBytes(bytes) }
        val uri = FileProvider.getUriForFile(this, "$packageName.files", file)
        startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(uri, mime).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
    }

    private fun save(bytes: ByteArray, mime: String, name: String) {
        // Before Android 10, saving to Downloads needs a storage permission, so the file is opened instead.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return open(bytes, mime, name)
        val row = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, mime)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, row)!!
        contentResolver.openOutputStream(uri)!!.use { it.write(bytes) }
    }

    private companion object { const val ASK = 7071 }
}
