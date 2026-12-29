package dev.tiko.tiko

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import org.json.JSONArray
import org.json.JSONObject

private const val STORE = "reminders"
private const val KEY = "list"
private const val CHANNEL = "reminders"

/** Inexact alarms, so no exact-alarm permission is needed. */
object Reminders {
    fun replace(context: Context, reminders: List<Map<String, Any>>) {
        val prefs = context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
        val alarms = context.getSystemService(AlarmManager::class.java)
        val old = JSONArray(prefs.getString(KEY, "[]"))
        for (i in 0 until old.length()) {
            alarms.cancel(alarm(context, old.getJSONObject(i)))
        }
        val next = JSONArray(reminders.map { JSONObject(it) })
        prefs.edit().putString(KEY, next.toString()).apply()
        schedule(context)
    }

    fun schedule(context: Context) {
        val prefs = context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
        val alarms = context.getSystemService(AlarmManager::class.java)
        val all = JSONArray(prefs.getString(KEY, "[]"))
        for (i in 0 until all.length()) {
            val r = all.getJSONObject(i)
            val at = r.getLong("at")
            if (at > System.currentTimeMillis()) {
                alarms.set(AlarmManager.RTC_WAKEUP, at, alarm(context, r))
            }
        }
    }

    private fun alarm(context: Context, r: JSONObject): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            r.getInt("id"),
            Intent(context, ReminderReceiver::class.java)
                .putExtra("id", r.getInt("id"))
                .putExtra("title", r.getString("title"))
                .putExtra("body", r.getString("body")),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL, "Reminders", NotificationManager.IMPORTANCE_DEFAULT),
        )
        val id = intent.getIntExtra("id", 0)
        val open = PendingIntent.getActivity(
            context,
            id,
            Intent(context, MainActivity::class.java)
                .putExtra(EXTRA_OPEN, "today")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        manager.notify(
            id,
            Notification.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_stat)
                .setContentTitle(intent.getStringExtra("title"))
                .setContentText(intent.getStringExtra("body"))
                .setContentIntent(open)
                .setAutoCancel(true)
                .build(),
        )
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Both a restart and an update drop the alarms. A new time or zone
        // may change the day the widgets show.
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED ->
                Reminders.schedule(context)
            Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> {}
            else -> return
        }
        if (Widgets.placed(context)) {
            val pending = goAsync()
            Background.run(context) { pending.finish() }
        }
    }
}
