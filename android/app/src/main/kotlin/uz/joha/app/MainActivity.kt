package uz.joha.app

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Biometriya oynasi FragmentActivity talab qiladi.
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Oxirgi ilovalar roʻyxatida qoldiq koʻrinmasin.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setRecentsScreenshotEnabled(false)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "uz.joha/screen")
            .setMethodCallHandler { call, result ->
                if (call.method != "secure") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val flag = WindowManager.LayoutParams.FLAG_SECURE
                if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                result.success(null)
            }
    }
}
