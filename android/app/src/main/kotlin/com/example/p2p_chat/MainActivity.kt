package com.example.p2p_chat

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.net.NetworkInterface

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "p2pchat/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getNativeLibDir" -> {
                        result.success(applicationInfo.nativeLibraryDir)
                    }
                    "startBackend" -> {
                        val dataDir = call.argument<String>("dataDir") ?: ""
                        val identity = call.argument<String>("identity") ?: ""
                        startGoProcess(dataDir, identity, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun getLanIpAddress(): String {
        try {
            val interfaces = NetworkInterface.getNetworkInterfaces()
            for (iface in interfaces) {
                if (iface.isLoopback || !iface.isUp) continue
                for (addr in iface.inetAddresses) {
                    if (addr.isLoopbackAddress) continue
                    val ip = addr.hostAddress ?: continue
                    if (ip.contains(":")) continue
                    if (ip.startsWith("192.168.") || ip.startsWith("10.") || ip.startsWith("172.")) {
                        return ip
                    }
                }
            }
        } catch (e: Exception) {
            android.util.Log.e("GoBackend", "Failed to get LAN IP: ${e.message}")
        }
        return ""
    }

    private fun startGoProcess(dataDir: String, identity: String, result: MethodChannel.Result) {
        try {
            val lanIp = getLanIpAddress()
            android.util.Log.d("GoBackend", "Detected LAN IP: $lanIp")

            val intent = Intent(this, P2PChatService::class.java).apply {
                putExtra("dataDir", dataDir)
                putExtra("identity", identity)
                putExtra("lanIp", lanIp)
            }
            startForegroundService(intent)
            result.success("started")
        } catch (e: Exception) {
            result.error("START_FAILED", e.message, null)
        }
    }
}