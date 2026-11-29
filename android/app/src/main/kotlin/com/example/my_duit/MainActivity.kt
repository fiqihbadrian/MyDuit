package com.example.my_duit

import android.content.Intent
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "myuang/notif"
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)

        val methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, channelName)
        channel = methodChannel
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "isAccessGranted" -> result.success(hasNotificationAccess())

                "openAccessSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }

                "listApps" -> result.success(InstalledApps.list(this))

                "setConfig" -> {
                    NotifStore.writeConfig(this, call.argument<String>("json").orEmpty())
                    result.success(null)
                }

                "drain" -> {
                    val payload = NotifStore.drain(this)
                    // Flutter owns the captures now; the summary alert has
                    // nothing left to point at.
                    NotificationManagerCompat.from(this)
                        .cancel(NotifStore.PENDING_ALERT_ID)
                    result.success(payload)
                }

                "queueSize" -> result.success(NotifStore.queueSize(this))

                else -> result.notImplemented()
            }
        }

        // A share that launched the app is queued rather than announced: Dart
        // has not subscribed to the channel yet, and the startup sync is about
        // to run anyway.
        ShareIntake.handle(this, intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        // The app is already in front, so nothing would drain the queue unless
        // it is told to. This is the only path where Dart hears about a share
        // as it happens.
        if (ShareIntake.handle(this, intent)) {
            channel?.invokeMethod("shareReceived", null)
        }
    }

    private fun hasNotificationAccess(): Boolean =
        NotificationManagerCompat.getEnabledListenerPackages(this).contains(packageName)
}
