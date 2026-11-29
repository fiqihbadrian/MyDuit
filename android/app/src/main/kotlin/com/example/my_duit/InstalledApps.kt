package com.example.my_duit

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import org.json.JSONArray
import org.json.JSONObject

/** Launcher apps on the device, so the wallet picker never guesses a package name. */
object InstalledApps {
    fun list(context: Context): String {
        val manager = context.packageManager
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)

        val resolved = try {
            manager.queryIntentActivities(intent, 0)
        } catch (e: Exception) {
            emptyList()
        }

        val seen = HashSet<String>()
        val apps = mutableListOf<Pair<String, String>>()
        for (info in resolved) {
            val packageId = info.activityInfo?.packageName ?: continue
            if (packageId == context.packageName) continue
            if (!seen.add(packageId)) continue

            val label = try {
                info.loadLabel(manager).toString()
            } catch (e: Exception) {
                packageId
            }
            apps.add(label to packageId)
        }

        apps.sortBy { it.first.lowercase() }

        val array = JSONArray()
        for ((label, packageId) in apps) {
            array.put(
                JSONObject()
                    .put("package", packageId)
                    .put("label", label)
            )
        }
        return array.toString()
    }

    fun isInstalled(context: Context, packageId: String): Boolean = try {
        context.packageManager.getApplicationInfo(packageId, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }
}
