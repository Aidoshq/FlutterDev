package com.kitap.kitap_final

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.util.Calendar

class ReadingReminder : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences("kitap_reading_reminder", Context.MODE_PRIVATE)
        if (!prefs.getBoolean("enabled", false)) return
        if (intent.action == Intent.ACTION_BOOT_COMPLETED || intent.action == Intent.ACTION_TIME_CHANGED || intent.action == Intent.ACTION_TIMEZONE_CHANGED) {
            schedule(context, prefs.getInt("hour", 20), prefs.getInt("minute", 0))
            return
        }
        show(context)
        schedule(context, prefs.getInt("hour", 20), prefs.getInt("minute", 0))
    }
    companion object {
        private const val CHANNEL = "kitap_reading_time"
        private fun alarmIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(context, 7301, Intent(context, ReadingReminder::class.java).setAction("kitap.READ"), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        fun allowed(context: Context): Boolean {
            if (Build.VERSION.SDK_INT >= 33 && context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 24 && !manager.areNotificationsEnabled()) return false
            if (Build.VERSION.SDK_INT >= 26 && manager.getNotificationChannel(CHANNEL)?.importance == NotificationManager.IMPORTANCE_NONE) return false
            return true
        }
        fun schedule(context: Context, hour: Int, minute: Int): Boolean {
            if (!allowed(context) || hour !in 0..23 || minute !in 0..59) return false
            val next = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour); set(Calendar.MINUTE, minute); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
            }
            val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, alarmIntent(context))
            context.getSharedPreferences("kitap_reading_reminder", Context.MODE_PRIVATE).edit().putBoolean("enabled", true).putInt("hour", hour).putInt("minute", minute).apply()
            return true
        }
        fun cancel(context: Context) {
            context.getSharedPreferences("kitap_reading_reminder", Context.MODE_PRIVATE).edit().putBoolean("enabled", false).apply()
            (context.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(alarmIntent(context))
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(7301)
        }
        @Suppress("DEPRECATION")
        fun show(context: Context): Boolean {
            if (!allowed(context)) return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(CHANNEL, "Reading reminders", NotificationManager.IMPORTANCE_DEFAULT))
            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val tap = launch?.let { PendingIntent.getActivity(context, 7302, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE) }
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
            builder.setSmallIcon(android.R.drawable.ic_dialog_info).setContentTitle("Time for a little reading.").setContentText("Your next chapter is waiting for you in kitap.").setAutoCancel(true)
            if (tap != null) builder.setContentIntent(tap)
            manager.notify(7301, builder.build())
            return true
        }
    }
}
