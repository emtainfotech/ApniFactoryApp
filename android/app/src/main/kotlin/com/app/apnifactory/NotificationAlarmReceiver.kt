package com.app.apnifactory

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class NotificationAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        NotificationScheduler.triggerImmediateSync(context)
        NotificationScheduler.scheduleNextAlarm(context)
    }
}
