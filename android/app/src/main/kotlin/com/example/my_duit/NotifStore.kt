package com.example.my_duit

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONArray
import org.json.JSONObject

/**
 * Bridge state between the Flutter layer and the notification listener.
 *
 * Flutter writes the wallet -> package links plus the default category ids.
 * The listener reads that config, and appends captured events to a queue that
 * Flutter drains whenever the app comes to the foreground.
 */
object NotifStore {
    /**
     * Fixed notification id for the "needs a nominal" summary.
     *
     * Unreadable captures all share this id on purpose: the alert is rewritten
     * instead of stacked, so a noisy linked app can never bury the shade.
     */
    const val PENDING_ALERT_ID = 0x4D5901

    private const val PREFS = "myuang_notif"
    private const val KEY_CONFIG = "config"
    private const val KEY_QUEUE = "queue"
    private const val KEY_SEEN = "seen"
    private const val KEY_RAW = "raw"

    private const val MAX_QUEUE = 200
    private const val MAX_SEEN = 80
    private const val MAX_RAW = 60

    /**
     * Long enough to swallow a re-post of the same notification (the listener
     * is re-bound on every app start and the system replays what is still in
     * the shade), short enough that paying the same amount at the same shop
     * twice in a row is not mistaken for one event.
     */
    private const val DEDUP_WINDOW_MS = 60 * 1000L

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun writeConfig(context: Context, json: String) {
        prefs(context).edit().putString(KEY_CONFIG, json).apply()
    }

    fun config(context: Context): JSONObject {
        val raw = prefs(context).getString(KEY_CONFIG, null) ?: return JSONObject()
        return try {
            JSONObject(raw)
        } catch (e: Exception) {
            JSONObject()
        }
    }

    /** package name -> wallet id */
    fun links(context: Context): Map<String, String> {
        val obj = config(context).optJSONObject("links") ?: return emptyMap()
        val out = HashMap<String, String>()
        for (key in obj.keys()) {
            val value = obj.optString(key)
            if (value.isNotEmpty()) out[key] = value
        }
        return out
    }

    fun walletName(context: Context, walletId: String): String {
        val obj = config(context).optJSONObject("wallets") ?: return ""
        return obj.optString(walletId)
    }

    fun defaultCategory(context: Context, type: String): String {
        val obj = config(context).optJSONObject("categories") ?: return ""
        return obj.optString(type)
    }

    /**
     * The category for a capture, chosen by its source app.
     *
     * Flutter pre-creates a direction-correct category per linked app ("Masuk
     * BCA" / "Keluar BCA") and ships the ids here, so a push is filed by where
     * it came from instead of by a single global default. Falls back to the
     * default for that direction only — never the other one.
     */
    fun categoryFor(context: Context, packageId: String, type: String): String {
        val perApp = config(context).optJSONObject("appCategories")
            ?.optJSONObject(packageId)
            ?.optString(type)
            .orEmpty()
        if (perApp.isNotEmpty()) return perApp
        return defaultCategory(context, type)
    }

    /**
     * Apps re-post the same notification on every update. Returns true when an
     * identical capture already landed inside the dedup window.
     */
    fun isDuplicate(context: Context, key: String): Boolean {
        val store = prefs(context)
        val now = System.currentTimeMillis()
        val seen = try {
            JSONArray(store.getString(KEY_SEEN, "[]"))
        } catch (e: Exception) {
            JSONArray()
        }

        val kept = JSONArray()
        var duplicate = false
        for (i in 0 until seen.length()) {
            val item = seen.optJSONObject(i) ?: continue
            if (now - item.optLong("at") > DEDUP_WINDOW_MS) continue
            if (item.optString("key") == key) duplicate = true
            kept.put(item)
        }
        if (!duplicate) {
            kept.put(JSONObject().put("key", key).put("at", now))
        }

        val trimmed = JSONArray()
        val start = maxOf(0, kept.length() - MAX_SEEN)
        for (i in start until kept.length()) trimmed.put(kept.get(i))
        store.edit().putString(KEY_SEEN, trimmed.toString()).apply()
        return duplicate
    }

    fun enqueue(context: Context, event: JSONObject) {
        val store = prefs(context)
        val queue = try {
            JSONArray(store.getString(KEY_QUEUE, "[]"))
        } catch (e: Exception) {
            JSONArray()
        }
        queue.put(event)

        val trimmed = JSONArray()
        val start = maxOf(0, queue.length() - MAX_QUEUE)
        for (i in start until queue.length()) trimmed.put(queue.get(i))
        store.edit().putString(KEY_QUEUE, trimmed.toString()).apply()
    }

    /**
     * Diagnostic trail of every notification a linked app posted, recorded
     * *before* any filter runs.
     *
     * A capture that never arrives and a capture the parser rejects look
     * identical from the outside — both are simply absent. Keeping the raw
     * stream is the only way to tell "the wallet did not notify" apart from
     * "we threw it away", and that decides whether there is anything to fix
     * in the parser at all.
     */
    fun appendRaw(context: Context, entry: JSONObject) {
        val store = prefs(context)
        val log = try {
            JSONArray(store.getString(KEY_RAW, "[]"))
        } catch (e: Exception) {
            JSONArray()
        }
        log.put(entry)

        val trimmed = JSONArray()
        val start = maxOf(0, log.length() - MAX_RAW)
        for (i in start until log.length()) trimmed.put(log.get(i))
        store.edit().putString(KEY_RAW, trimmed.toString()).apply()
    }

    fun rawLog(context: Context): String = prefs(context).getString(KEY_RAW, "[]") ?: "[]"

    fun clearRaw(context: Context) {
        prefs(context).edit().remove(KEY_RAW).apply()
    }

    fun queueSize(context: Context): Int {
        val raw = prefs(context).getString(KEY_QUEUE, "[]") ?: "[]"
        return try {
            JSONArray(raw).length()
        } catch (e: Exception) {
            0
        }
    }

    /** How many queued captures still need a nominal from the user. */
    fun pendingCount(context: Context): Int {
        val raw = prefs(context).getString(KEY_QUEUE, "[]") ?: "[]"
        return try {
            val queue = JSONArray(raw)
            var count = 0
            for (i in 0 until queue.length()) {
                if (queue.optJSONObject(i)?.optString("status") == "pending") count++
            }
            count
        } catch (e: Exception) {
            0
        }
    }

    /** Returns every queued event and empties the queue in one step. */
    fun drain(context: Context): String {
        val store = prefs(context)
        val raw = store.getString(KEY_QUEUE, "[]") ?: "[]"
        store.edit().putString(KEY_QUEUE, "[]").apply()
        return raw
    }
}
