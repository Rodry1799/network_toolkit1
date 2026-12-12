package com.mohamedbazza.networktoolkit

import android.content.Context
import android.content.Intent
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * قناة صغيرة لجلب قيم الواي فاي التي لا توفّرها الحزم العامة
 * (قوة الإشارة، التردد، سرعة الرابط) ولفتح إعدادات الموقع.
 */
class MainActivity : FlutterActivity() {

    private val channelName = "com.mohamedbazza.networktoolkit/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "wifiExtras" -> result.success(wifiExtras())
                    "openLocationSettings" ->
                        result.success(openSystemSettings(Settings.ACTION_LOCATION_SOURCE_SETTINGS))
                    else -> result.notImplemented()
                }
            }
    }

    private fun openSystemSettings(action: String): Boolean {
        return try {
            val intent = Intent(action)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun wifiExtras(): Map<String, Any> {
        val values = HashMap<String, Any>()
        try {
            val manager = applicationContext
                .getSystemService(Context.WIFI_SERVICE) as? WifiManager ?: return values
            @Suppress("DEPRECATION")
            val info = manager.connectionInfo ?: return values
            @Suppress("DEPRECATION")
            val rssi = info.rssi
            if (rssi < 0 && rssi > -127) {
                values["rssi"] = rssi
            }
            @Suppress("DEPRECATION")
            val frequency = info.frequency
            if (frequency > 0) {
                values["frequency"] = frequency
            }
            @Suppress("DEPRECATION")
            val linkSpeed = info.linkSpeed
            if (linkSpeed > 0) {
                values["linkSpeed"] = linkSpeed
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val standard = info.wifiStandard
                if (standard > 0) {
                    values["wifiStandard"] = standard
                }
            }
        } catch (e: Exception) {
            // نرجع ما تجمّع؛ الواجهة تعرض «غير متاح» للناقص.
        }
        return values
    }
}
