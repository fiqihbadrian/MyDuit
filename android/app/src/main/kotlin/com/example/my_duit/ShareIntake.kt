package com.example.my_duit

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import org.json.JSONObject
import java.io.File

/**
 * Turns an inbound "Bagikan" into the same event the notification listener
 * produces, so both land in one queue and one code path records them.
 *
 * Nothing here is filtered. A share whose amount cannot be read is still kept
 * and still surfaces in the pending list, because the relevance gate exists to
 * suppress noise from an automatic stream — applying it to a deliberate tap
 * would make the feature look broken instead of quiet.
 */
object ShareIntake {
    private const val TAG = "MyUangRaw"
    private const val IMAGE_DIR = "shared_receipts"

    /** Returns true when this intent was a share and has been queued. */
    fun handle(context: Context, intent: Intent?): Boolean {
        if (intent == null || intent.action != Intent.ACTION_SEND) return false

        val text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()?.trim().orEmpty()
        val subject = intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()?.trim().orEmpty()
        val image = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
            ?: (intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri)

        // A receipt shared as a picture has no text to read, but it is still
        // worth keeping: the pending list shows the image so the user can type
        // the amount off it instead of hunting for the app again.
        if (text.isEmpty() && image == null) return false

        val source = sourcePackage(context, intent)
        val parsed = NotifParser.parse(subject, text)
        val walletId = NotifStore.links(context)[source].orEmpty()
        val amount = parsed.amount

        val event = JSONObject().apply {
            put("id", "shr_${System.currentTimeMillis()}_${(0..999).random()}")
            put("package", source)
            put("app", appLabel(context, source))
            put("title", subject)
            put("body", text)
            put("walletId", walletId)
            put("walletName", if (walletId.isEmpty()) "" else NotifStore.walletName(context, walletId))
            put("amount", amount ?: JSONObject.NULL)
            put("type", parsed.type)
            put("merchant", parsed.merchant ?: JSONObject.NULL)
            put(
                "categoryId",
                if (walletId.isEmpty()) "" else NotifStore.categoryFor(context, source, parsed.type),
            )
            put("postedAt", System.currentTimeMillis())
            // Only a share that already knows where it belongs is written
            // straight away. The rest waits for the user rather than guessing
            // a wallet, because a wrong wallet silently corrupts the balance.
            put("status", if (amount != null && walletId.isNotEmpty()) "auto" else "pending")
            put("via", "share")
            put("imagePath", image?.let { copyImage(context, it) } ?: JSONObject.NULL)
        }

        NotifStore.enqueue(context, event)
        Log.i(TAG, "shared | $source | $subject | $text")

        // Cleared here rather than by the caller: the intent outlives this
        // call, so an activity recreation would otherwise queue the same
        // receipt a second time.
        intent.action = null
        return true
    }

    /**
     * Which app sent the share.
     *
     * The text usually names the wallet ("...di aplikasi DANA"), but that is
     * prose and cannot be parsed reliably. The system Sharesheet stamps the
     * sender onto the intent instead, which is exact.
     */
    private fun sourcePackage(context: Context, intent: Intent): String {
        intent.`package`?.let { if (it.isNotEmpty() && it != context.packageName) return it }

        intent.getParcelableExtra<Uri>(Intent.EXTRA_REFERRER)
            ?.authority
            ?.let { if (it.isNotEmpty() && it != context.packageName) return it }

        intent.getStringExtra(Intent.EXTRA_REFERRER_NAME)
            ?.let { name ->
                val authority = Uri.parse(name).authority
                if (!authority.isNullOrEmpty() && authority != context.packageName) return authority
            }

        return ""
    }

    private fun appLabel(context: Context, packageId: String): String {
        if (packageId.isEmpty()) return "Bagikan"
        return try {
            val info = context.packageManager.getApplicationInfo(packageId, 0)
            context.packageManager.getApplicationLabel(info).toString()
        } catch (e: Exception) {
            packageId
        }
    }

    /**
     * The share URI points at the sender's private cache, which is gone the
     * moment that app is cleaned up. Copying it into our own files directory is
     * what makes the receipt still readable when the user gets to it later.
     */
    private fun copyImage(context: Context, uri: Uri): String? = try {
        val dir = File(context.filesDir, IMAGE_DIR).apply { mkdirs() }
        val target = File(dir, "receipt_${System.currentTimeMillis()}.jpg")
        context.contentResolver.openInputStream(uri)?.use { input ->
            target.outputStream().use { output -> input.copyTo(output) }
        }
        if (target.length() > 0) target.absolutePath else null
    } catch (e: Exception) {
        null
    }
}
