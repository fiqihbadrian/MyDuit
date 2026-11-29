package com.example.my_duit

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import android.os.Bundle
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONObject
import java.text.NumberFormat
import java.util.Locale

/**
 * Watches the notification stream for the packages the user linked to a wallet.
 *
 * Parsing happens here rather than in Dart so the "saldo berkurang" alert still
 * fires when the Flutter engine is not running. Flutter picks the parsed events
 * up later and writes the real transactions.
 */
class NotifListenerService : NotificationListenerService() {

    companion object {
        private const val CHANNEL_ID = "myuang_activity"
        private const val CHANNEL_NAME = "Aktivitas Wallet"
        private const val RAW_TAG = "MyUangRaw"
    }

    /// Logcat is world-readable to anyone with a cable, and this line fires for
    /// every notification on the device. It is the only way to tell "the wallet
    /// posted nothing" from "we dropped it", so it stays — but only in a debug
    /// build. The on-disk trail in [NotifStore] covers the release build.
    private val isDebuggable: Boolean by lazy {
        (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        val notification = sbn?.notification ?: return
        val packageId = sbn.packageName ?: return
        if (packageId == packageName) return

        val extras = notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString().orEmpty().trim()
        val body = buildBody(extras)

        if (isDebuggable) {
            Log.i(RAW_TAG, "posted | $packageId | $title | $body")
        }

        val walletId = NotifStore.links(this)[packageId] ?: return

        // Checked after the link lookup so that a receipt wrapped in a group
        // summary shows up in the diagnostic log instead of vanishing here.
        if (notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) {
            recordRaw(packageId, title, body, notification.flags, "group_summary", null)
            return
        }

        if (title.isEmpty() && body.isEmpty()) {
            recordRaw(packageId, title, body, notification.flags, "empty", null)
            return
        }

        val parsed = NotifParser.parse(title, body)
        // Chat, promos and shipping updates are the bulk of what a linked app
        // pushes. Dropping them here is what keeps the alert from becoming spam.
        if (!parsed.relevant) {
            recordRaw(packageId, title, body, notification.flags, "not_relevant", parsed)
            return
        }

        if (NotifStore.isDuplicate(this, "${sbn.key}|$title|$body")) {
            recordRaw(packageId, title, body, notification.flags, "duplicate", parsed)
            return
        }

        recordRaw(packageId, title, body, notification.flags, "accepted", parsed)

        val walletName = NotifStore.walletName(this, walletId).ifEmpty { "Wallet" }
        val amount = parsed.amount

        val event = JSONObject().apply {
            put("id", "ntf_${System.currentTimeMillis()}_${(0..999).random()}")
            put("package", packageId)
            put("app", appLabel(packageId))
            put("title", title)
            put("body", body)
            put("walletId", walletId)
            put("walletName", walletName)
            put("amount", amount ?: JSONObject.NULL)
            put("type", parsed.type)
            put("merchant", parsed.merchant ?: JSONObject.NULL)
            put("categoryId", NotifStore.categoryFor(this@NotifListenerService, packageId, parsed.type))
            put("postedAt", System.currentTimeMillis())
            put("status", if (amount != null) "auto" else "pending")
        }

        NotifStore.enqueue(this, event)
        if (amount != null) {
            postAmountAlert(amount, parsed.type, walletName, parsed.merchant)
        } else {
            postPendingAlert()
        }
    }

    /**
     * Writes one line per posted notification, both to SharedPreferences (so it
     * survives a disconnect) and to logcat (so it can be watched live while a
     * payment is made).
     */
    private fun recordRaw(
        packageId: String,
        title: String,
        body: String,
        flags: Int,
        gate: String,
        parsed: NotifParser.Parsed?,
    ) {
        try {
            NotifStore.appendRaw(this, JSONObject().apply {
                put("at", System.currentTimeMillis())
                put("pkg", packageId)
                put("title", title)
                put("body", body)
                put("flags", flags)
                put("gate", gate)
                put("amount", parsed?.amount ?: JSONObject.NULL)
                put("type", parsed?.type ?: JSONObject.NULL)
                put("merchant", parsed?.merchant ?: JSONObject.NULL)
            })
            Log.i(RAW_TAG, "$gate | $packageId | $title | $body")
        } catch (e: Exception) {
            // Diagnostics must never take the listener down with them.
        }
    }

    private fun buildBody(extras: Bundle): String {
        val parts = mutableListOf<String>()
        extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.let { parts.add(it) }
        extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.let { parts.add(it) }
        extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.let { parts.add(it) }
        extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
            ?.forEach { line -> line?.toString()?.let { parts.add(it) } }

        return parts.map { it.trim() }.filter { it.isNotEmpty() }.distinct().joinToString(" ")
    }

    private fun appLabel(packageId: String): String = try {
        val info = packageManager.getApplicationInfo(packageId, 0)
        packageManager.getApplicationLabel(info).toString()
    } catch (e: Exception) {
        packageId
    }

    private fun postAmountAlert(
        amount: Double,
        type: String,
        walletName: String,
        merchant: String?,
    ) {
        if (!canNotify()) return

        val formatter = NumberFormat.getNumberInstance(Locale("in", "ID")).apply {
            maximumFractionDigits = 0
        }
        val verb = if (type == "income") "bertambah" else "berkurang"
        val title = "Saldo $verb Rp ${formatter.format(amount)}"
        val text = if (merchant.isNullOrBlank()) walletName else "$walletName • $merchant"

        ensureChannel()

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
        contentIntent()?.let { builder.setContentIntent(it) }

        NotificationManagerCompat.from(this)
            .notify(System.currentTimeMillis().toInt(), builder.build())
    }

    /**
     * One shared alert for every capture whose nominal could not be read.
     *
     * Reusing [NotifStore.PENDING_ALERT_ID] means the count goes up in place
     * instead of one notification per event.
     */
    private fun postPendingAlert() {
        if (!canNotify()) return

        val waiting = NotifStore.pendingCount(this)
        val title = "Transaksi perlu dilengkapi"
        val text = if (waiting == 1) {
            "1 transaksi menunggu nominal. Buka MyUang untuk melengkapi."
        } else {
            "$waiting transaksi menunggu nominal. Buka MyUang untuk melengkapi."
        }

        ensureChannel()

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
        contentIntent()?.let { builder.setContentIntent(it) }

        NotificationManagerCompat.from(this)
            .notify(NotifStore.PENDING_ALERT_ID, builder.build())
    }

    private fun canNotify(): Boolean =
        NotificationManagerCompat.from(this).areNotificationsEnabled()

    private fun contentIntent(): PendingIntent? {
        val launch = packageManager.getLaunchIntentForPackage(packageName) ?: return null
        return PendingIntent.getActivity(
            this,
            0,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "Catatan otomatis dari notifikasi e-wallet dan bank"
        }
        manager.createNotificationChannel(channel)
    }
}
