package mr.majorbac.majorbac

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.speech.RecognizerIntent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// The system's dictation dialog (the Google app, online), for languages the phone cannot
/// recognise offline: on many phones there is no offline Arabic pack at all.
class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "majorbac/voice").setMethodCallHandler { call, result ->
            if (call.method != "recognize") return@setMethodCallHandler result.notImplemented()
            val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                putExtra(RecognizerIntent.EXTRA_LANGUAGE, call.argument<String>("lang") ?: "ar-SA")
                putExtra(RecognizerIntent.EXTRA_PROMPT, call.argument<String>("prompt") ?: "")
            }
            pending?.success(null)
            pending = result
            try {
                startActivityForResult(intent, REQUEST)
            } catch (e: ActivityNotFoundException) {
                pending = null
                result.success(null)
            }
        }
    }

    @Deprecated("The Flutter embedding still routes results here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST) return
        val text = if (resultCode == Activity.RESULT_OK) data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull() else null
        pending?.success(text)
        pending = null
    }

    companion object {
        private const val REQUEST = 4711
    }
}
