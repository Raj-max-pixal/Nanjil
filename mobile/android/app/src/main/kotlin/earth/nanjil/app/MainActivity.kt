package earth.nanjil.app

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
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

    // Opened documents are kept only until the app starts again.
    private val shared get() = File(cacheDir, "opened")

    override fun onCreate(savedInstanceState: Bundle?) {
        if (savedInstanceState == null) {
            shared.deleteRecursively()
            firstLink = signInLink(intent)
        }
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        signInLink(intent)?.let { channel?.invokeMethod("link", it) }
    }

    private fun signInLink(intent: Intent?): String? = intent?.dataString?.takeIf { it.startsWith("naanjil://signin") }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "naanjil/tools").apply {
            setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "firstLink" -> { result.success(firstLink); firstLink = null }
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
}
