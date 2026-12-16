package com.app.apnifactory

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.app.apnifactory/bg_notif"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        NotificationScheduler.schedule(applicationContext)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "scheduleSync" -> {
                    NotificationScheduler.schedule(applicationContext)
                    result.success(true)
                }
                "triggerImmediateSync" -> {
                    NotificationScheduler.triggerImmediateSync(applicationContext)
                    result.success(true)
                }
                "markSeenUpTo" -> {
                    val maxId = (call.argument<Number>("maxId")?.toLong()) ?: 0L
                    NotificationScheduler.markSeenUpTo(applicationContext, maxId)
                    result.success(true)
                }
                "getAppVersion" -> {
                    try {
                        val pInfo = packageManager.getPackageInfo(packageName, 0)
                        val vCode = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
                            pInfo.longVersionCode
                        } else {
                            @Suppress("DEPRECATION")
                            pInfo.versionCode.toLong()
                        }
                        result.success(mapOf(
                            "versionCode" to vCode,
                            "versionName" to (pInfo.versionName ?: "")
                        ))
                    } catch (e: Exception) {
                        result.success(mapOf("versionCode" to 0L, "versionName" to ""))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
