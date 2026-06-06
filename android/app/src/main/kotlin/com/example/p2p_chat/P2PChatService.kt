package com.example.p2p_chat

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.os.IBinder
import androidx.core.app.NotificationCompat

class P2PChatService : Service() {
    private var goProcess: Process? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    val dataDir = intent?.getStringExtra("dataDir") ?: ""
    val identity = intent?.getStringExtra("identity") ?: ""
    val lanIp = intent?.getStringExtra("lanIp") ?: ""  // ADD THIS

    createNotificationChannel()

    val notification = NotificationCompat.Builder(this, "p2pchat")
        .setContentTitle("Ağdaş")
        .setContentText("P2P bağlantı aktif")
        .setSmallIcon(android.R.drawable.ic_dialog_info)
        .setPriority(NotificationCompat.PRIORITY_LOW)
        .build()

    startForeground(1, notification)

    startGoProcess(dataDir, identity, lanIp)  // PASS lanIp

    return START_NOT_STICKY
}

    override fun onTaskRemoved(rootIntent: Intent?) {
        goProcess?.destroy()
        stopSelf()
        super.onTaskRemoved(rootIntent)
    }

    private fun startGoProcess(dataDir: String, identity: String, lanIp: String) {
        try {
            val nativeLibDir = applicationInfo.nativeLibraryDir
            val binaryPath = "$nativeLibDir/libp2pchat.so"

            val args = mutableListOf("/system/bin/linker64", binaryPath, "-datadir", dataDir)
            if (identity.isNotEmpty()) {
                args.add("-identity")
                args.add(identity)
            }
            if (lanIp.isNotEmpty()) {
                args.add("-listenip")
                args.add(lanIp)
            }

            goProcess = Runtime.getRuntime().exec(args.toTypedArray())

            Thread {
                goProcess!!.inputStream.bufferedReader().forEachLine {
                    android.util.Log.d("GoBackend", "STDOUT: $it")
                }
            }.start()

            Thread {
                goProcess!!.errorStream.bufferedReader().forEachLine {
                    android.util.Log.d("GoBackend", "STDERR: $it")
                }
            }.start()

        } catch (e: Exception) {
            android.util.Log.e("GoBackend", "Failed to start: ${e.message}")
        }
    }

    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            "p2pchat",
            "Ağdaş P2P Chat",
            NotificationManager.IMPORTANCE_LOW
        )
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(channel)
    }

    override fun onDestroy() {
        goProcess?.destroy()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}