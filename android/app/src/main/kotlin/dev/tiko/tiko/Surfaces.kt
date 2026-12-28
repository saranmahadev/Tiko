package dev.tiko.tiko

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.service.quicksettings.TileService
import android.widget.RemoteViews

private const val PREFS = "widget"

private fun open(context: Context, action: String): Intent =
    Intent(context, MainActivity::class.java)
        .putExtra(EXTRA_OPEN, action)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)

private fun pending(context: Context, code: Int, action: String): PendingIntent =
    PendingIntent.getActivity(
        context,
        code,
        open(context, action),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

/** Today's first tasks and an add button. Titles are left out when locked. */
class TodayWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val lines = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString("lines", "")
        val views = RemoteViews(context.packageName, R.layout.today_widget)
        views.setTextViewText(
            R.id.lines,
            if (lines.isNullOrEmpty()) context.getString(R.string.open_tiko) else lines,
        )
        views.setOnClickPendingIntent(R.id.lines, pending(context, 1, "today"))
        views.setOnClickPendingIntent(R.id.add, pending(context, 2, "add"))
        manager.updateAppWidget(ids, views)
    }

    companion object {
        fun update(context: Context, lines: String) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit().putString("lines", lines).apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, TodayWidget::class.java),
            )
            TodayWidget().onUpdate(context, manager, ids)
        }
    }
}

class AddTile : TileService() {
    override fun onClick() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(pending(this, 3, "add"))
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(open(this, "add"))
        }
    }
}
