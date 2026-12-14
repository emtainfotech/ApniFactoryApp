package com.app.apnifactory

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

class NotificationSyncWorker(
    private val appContext: Context,
    workerParams: WorkerParameters
) : Worker(appContext, workerParams) {

    companion object {
        private const val TAG = "ApniBgNotifWorker"
        const val CHANNEL_ID = "high_importance_channel"
        private const val PREFS_NAME = "apni_factory_bg_notif_prefs"
        private const val KEY_LAST_SEEN_ID = "last_seen_notif_id"
        private const val KEY_SEEDED = "seeded_initial_notif_id"
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"
        private const val API_URL_TEMPLATE =
            "https://portal.apnifactory.co.in/api/notification?customer_id="
    }

    override fun doWork(): Result {
        return try {
            val flutterPrefs = appContext.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            val isLoggedIn = flutterPrefs.getBoolean("flutter.isLoggedInKey", false)
            val customerId = flutterPrefs.getString("flutter.userLoginIdKey", "")?.trim() ?: ""
            val authToken = flutterPrefs.getString("flutter.authTokenKey", "")?.trim() ?: ""

            if (!isLoggedIn || customerId.isEmpty()) {
                return Result.success()
            }

            ensureHighImportanceChannel()

            val responseBody = fetchNotificationsJson(customerId, authToken) ?: return Result.retry()
            val root = JSONObject(responseBody)
            if (!root.optBoolean("status", false)) {
                return Result.success()
            }

            val items: JSONArray = root.optJSONArray("data") ?: return Result.success()
            if (items.length() == 0) {
                return Result.success()
            }

            val bgPrefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val seeded = bgPrefs.getBoolean(KEY_SEEDED, false)
            var lastSeenId = bgPrefs.getLong(KEY_LAST_SEEN_ID, 0L)

            var maxIdInFeed = lastSeenId
            val freshItems = mutableListOf<JSONObject>()

            for (i in 0 until items.length()) {
                val obj = items.optJSONObject(i) ?: continue
                val id = obj.optLong("id", 0L)
                if (id > maxIdInFeed) {
                    maxIdInFeed = id
                }
            }

            if (!seeded) {
                // On very first run, only show unread notifications from the last 10 minutes (if any),
                // and seed lastSeenId so older historical rows are not replayed as popups.
                val nowMs = System.currentTimeMillis()
                for (i in 0 until items.length()) {
                    val obj = items.optJSONObject(i) ?: continue
                    val msgRead = obj.optInt("msgread", 0)
                    val createdAt = obj.optString("created_at", "")
                    val ageMs = parseServerTimeDiffMs(createdAt, nowMs)
                    if (msgRead == 0 && ageMs in 0..600_000L && freshItems.size < 2) {
                        freshItems.add(obj)
                    }
                }
                bgPrefs.edit()
                    .putBoolean(KEY_SEEDED, true)
                    .putLong(KEY_LAST_SEEN_ID, maxIdInFeed)
                    .apply()
            } else {
                for (i in 0 until items.length()) {
                    val obj = items.optJSONObject(i) ?: continue
                    val id = obj.optLong("id", 0L)
                    val msgRead = obj.optInt("msgread", 0)
                    if (id > lastSeenId && msgRead == 0) {
                        freshItems.add(obj)
                    }
                }
                if (maxIdInFeed > lastSeenId) {
                    bgPrefs.edit().putLong(KEY_LAST_SEEN_ID, maxIdInFeed).apply()
                }
            }

            // Show oldest-to-newest so Notification Center ordering matches arrival order
            for (obj in freshItems.asReversed()) {
                showSystemNotification(obj)
            }

            Result.success()
        } catch (t: Throwable) {
            Log.e(TAG, "Background notification sync error: ${t.message}")
            Result.retry()
        }
    }

    private fun fetchNotificationsJson(customerId: String, authToken: String): String? {
        var conn: HttpURLConnection? = null
        return try {
            val url = URL(API_URL_TEMPLATE + customerId)
            conn = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 10_000
                readTimeout = 12_000
                setRequestProperty("Accept", "application/json")
                if (authToken.isNotEmpty()) {
                    setRequestProperty("Authorization", "Bearer $authToken")
                }
            }
            if (conn.responseCode in 200..299) {
                conn.inputStream.bufferedReader().use { it.readText() }
            } else {
                null
            }
        } catch (t: Throwable) {
            Log.w(TAG, "HTTP fetch failed: ${t.message}")
            null
        } finally {
            conn?.disconnect()
        }
    }

    private fun showSystemNotification(obj: JSONObject) {
        val notifId = obj.optLong("id", System.currentTimeMillis() / 1000).toInt()
        val title = obj.optString("title", "Apni Factory").ifBlank { "Apni Factory" }
        val body = obj.optString("body", "").ifBlank { obj.optString("msg", "") }
        val imageUrl = obj.optString("image", "").trim()

        val launchIntent = Intent(appContext, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("open_notifications", true)
            putExtra("screen", obj.optString("screen", "none"))
            putExtra("screenid", obj.optString("screenid", ""))
        }

        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val pendingIntent = PendingIntent.getActivity(appContext, notifId, launchIntent, pendingFlags)

        val builder = NotificationCompat.Builder(appContext, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setDefaults(NotificationCompat.DEFAULT_ALL)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(pendingIntent)

        val bitmap = if (imageUrl.startsWith("http")) downloadBitmap(imageUrl) else null
        if (bitmap != null) {
            builder.setStyle(
                NotificationCompat.BigPictureStyle()
                    .bigPicture(bitmap)
                    .setBigContentTitle(title)
                    .setSummaryText(body)
            )
        } else {
            builder.setStyle(NotificationCompat.BigTextStyle().bigText(body))
        }

        val nm = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.notify(notifId, builder.build())
    }

    private fun downloadBitmap(urlStr: String): Bitmap? {
        var conn: HttpURLConnection? = null
        return try {
            val url = URL(urlStr)
            conn = (url.openConnection() as HttpURLConnection).apply {
                connectTimeout = 5_000
                readTimeout = 7_000
                doInput = true
            }
            if (conn.responseCode == 200) {
                conn.inputStream.use { BitmapFactory.decodeStream(it) }
            } else {
                null
            }
        } catch (_: Throwable) {
            null
        } finally {
            conn?.disconnect()
        }
    }

    private fun ensureHighImportanceChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "High Importance Notification",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Order, return, and factory offer alerts"
                    enableVibration(true)
                    setSound(soundUri, attrs)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun parseServerTimeDiffMs(createdAt: String, nowMs: Long): Long {
        if (createdAt.isBlank()) return Long.MAX_VALUE
        return try {
            val sdf = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).apply {
                timeZone = TimeZone.getTimeZone("UTC")
            }
            val parsed = sdf.parse(createdAt) ?: return Long.MAX_VALUE
            nowMs - parsed.time
        } catch (_: Throwable) {
            Long.MAX_VALUE
        }
    }
}
