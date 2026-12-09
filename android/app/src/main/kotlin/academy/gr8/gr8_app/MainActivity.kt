package academy.gr8.gr8_app

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Set the native flag before Flutter attaches any learner content.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "gr8/content_protection"
        ).setMethodCallHandler { call, result ->
            if (call.method != "enable") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                val secure = (window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE) != 0
                if (secure) {
                    result.success(null)
                } else {
                    result.error("capture_unavailable", "Secure window flag not set", null)
                }
            } catch (_: Exception) {
                result.error("capture_unavailable", "Secure window flag unavailable", null)
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "gr8/content_protection"
        ).setMethodCallHandler(null)
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
