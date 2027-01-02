package io.oxisoft.oxidrive

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// Vault channel (DR-126 stage 5). "protection" reports which hardware key store the device
// offers; capability only, no key is created here. Feature names are literals so minSdk 29
// builds can ask for the API 31 hardware_keystore feature too.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "io.oxisoft.oxidrive/vault")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "protection" -> result.success(protection())
                    else -> result.notImplemented()
                }
            }
    }

    private fun protection(): String {
        val pm = packageManager
        return when {
            pm.hasSystemFeature("android.hardware.strongbox_keystore") -> "strongBox"
            pm.hasSystemFeature("android.hardware.hardware_keystore") -> "tee"
            else -> "none"
        }
    }
}
