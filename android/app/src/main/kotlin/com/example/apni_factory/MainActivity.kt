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
                else -> result.notImplemented()
            }
        }
    }
}
