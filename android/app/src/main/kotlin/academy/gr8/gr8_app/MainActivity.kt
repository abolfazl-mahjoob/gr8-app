package academy.gr8.gr8_app

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "academy.gr8/capture_guard"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "acquire" -> {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(
                        (window.attributes.flags and WindowManager.LayoutParams.FLAG_SECURE) != 0
                    )
                }
                "release" -> {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
