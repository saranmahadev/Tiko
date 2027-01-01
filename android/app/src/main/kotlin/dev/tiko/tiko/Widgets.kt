package dev.tiko.tiko

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.service.quicksettings.TileService
import android.text.SpannableString
import android.text.Spanned
import android.text.style.StrikethroughSpan
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

private const val SEGMENTS = 12
private const val BARS = 6

/** A tap that opens the app at [action]. */
fun openIntent(context: Context, action: String): PendingIntent = tap(context, "open", action)

/** A tap that changes the data without opening the app. */
private fun doIntent(context: Context, action: String): PendingIntent = tap(context, "do", action)

private fun tap(context: Context, kind: String, action: String): PendingIntent =
    PendingIntent.getActivity(
        context,
        0,
        Intent(context, WidgetTapActivity::class.java)
            // Makes each of these a different PendingIntent.
            .setData(Uri.parse("tiko://widget/$kind/" + Uri.encode(action)))
            .putExtra(kind, action)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

/** Rows fill in which task, so this one has to stay open to change. */
private fun rowTemplate(context: Context): PendingIntent =
    PendingIntent.getActivity(
        context,
        1,
        Intent(context, WidgetTapActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0,
    )

private fun show(views: RemoteViews, id: Int, visible: Boolean) =
    views.setViewVisibility(id, if (visible) View.VISIBLE else View.GONE)

fun struck(text: String): CharSequence = SpannableString(text).apply {
    setSpan(StrikethroughSpan(), 0, length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
}

/** The list a list widget was set to, or the Inbox if that one has gone. */
fun chosenList(context: Context, data: JSONObject, widget: Int): JSONObject? {
    val lists = data.getJSONArray("lists")
    val id = WidgetStore.listOf(context, widget)
    val all = List(lists.length()) { lists.getJSONObject(it) }
    return all.firstOrNull { it.getString("id") == id } ?: all.firstOrNull()
}

/** One widget kind: how it is drawn from the stored data. */
abstract class TikoWidget(private val layout: Int) : AppWidgetProvider() {
    abstract fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int)

    open val scrolls: Boolean = false

    fun render(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val data = WidgetStore.load(context)
        for (id in ids) {
            val views = RemoteViews(context.packageName, layout)
            if (data != null) {
                draw(context, views, data, id)
            } else {
                views.setOnClickPendingIntent(R.id.root, openIntent(context, "today"))
            }
            manager.updateAppWidget(id, views)
        }
        if (scrolls) manager.notifyAppWidgetViewDataChanged(ids, R.id.list)
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context, manager, ids)
        val day = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        // Newly placed, or left over from another day.
        if (WidgetStore.load(context)?.optString("date") != day) {
            val pending = goAsync()
            Background.run(context) { pending.finish() }
        }
    }

    override fun onDeleted(context: Context, ids: IntArray) = WidgetStore.forget(context, ids)

    /** Fills the scrolling list and its empty state. */
    protected fun list(context: Context, views: RemoteViews, kind: String, id: Int) {
        val adapter = Intent(context, WidgetListService::class.java)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            .putExtra("kind", kind)
            .setData(Uri.parse("tiko://rows/$kind/$id"))
        @Suppress("DEPRECATION")
        views.setRemoteAdapter(R.id.list, adapter)
        views.setEmptyView(R.id.list, R.id.empty)
        views.setPendingIntentTemplate(R.id.list, rowTemplate(context))
    }

    protected fun message(
        views: RemoteViews,
        icon: Int,
        title: String,
        sub: String,
    ) {
        views.setImageViewResource(R.id.empty_icon, icon)
        views.setTextViewText(R.id.empty_title, title)
        views.setTextViewText(R.id.empty_sub, sub)
    }
}

object Widgets {
    private val all = listOf(
        TodayWidget(), ListWidget(), WeekWidget(), NextWidget(),
        LeftWidget(), QuickWidget(), OverdueWidget(), AddWidget(),
    )

    private fun ids(context: Context, manager: AppWidgetManager, widget: TikoWidget) =
        manager.getAppWidgetIds(ComponentName(context, widget.javaClass))

    fun placed(context: Context): Boolean {
        val manager = AppWidgetManager.getInstance(context)
        return all.any { ids(context, manager, it).isNotEmpty() }
    }

    fun renderAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (widget in all) {
            val ids = ids(context, manager, widget)
            if (ids.isNotEmpty()) widget.render(context, manager, ids)
        }
        if (placed(context)) WidgetRefreshReceiver.atMidnight(context)
    }
}

class TodayWidget : TikoWidget(R.layout.w_today) {
    override val scrolls = true

    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        val today = data.getJSONObject("today")
        val done = today.getInt("done")
        val total = today.getInt("total")
        views.setTextViewText(R.id.day, data.getString("day"))
        views.setTextViewText(R.id.weekday, data.getString("weekday"))
        views.setTextViewText(R.id.sub, if (total == 0) "Nothing planned" else "$done of $total done")
        views.removeAllViews(R.id.segments)
        val count = minOf(total, SEGMENTS)
        for (i in 0 until count) {
            val on = i < done * count / total
            views.addView(
                R.id.segments,
                RemoteViews(context.packageName, if (on) R.layout.w_seg_on else R.layout.w_seg_off),
            )
        }
        list(context, views, "today", id)
        when {
            data.getBoolean("locked") -> message(
                views, R.drawable.w_ic_lock, "Locked",
                context.resources.getQuantityString(R.plurals.left_today, total - done, total - done),
            )
            total == 0 -> message(views, R.drawable.w_ic_plus, "A clear day", "Tap + to add a task.")
            else -> message(views, R.drawable.w_ic_check, "All done for today", "$done of $total.")
        }
        views.setOnClickPendingIntent(R.id.head, openIntent(context, "today"))
        views.setOnClickPendingIntent(R.id.empty, openIntent(context, "today"))
        views.setOnClickPendingIntent(R.id.add, openIntent(context, "add"))
    }
}

class ListWidget : TikoWidget(R.layout.w_list) {
    override val scrolls = true

    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        val locked = data.getBoolean("locked")
        val chosen = chosenList(context, data, id)
        val done = chosen?.getInt("done") ?: 0
        val total = chosen?.getInt("total") ?: 0
        views.setTextViewText(R.id.name, chosen?.getString("name") ?: "Tiko")
        views.setTextViewText(R.id.sub, if (locked) "" else "${total - done} left")
        views.setProgressBar(R.id.progress, maxOf(total, 1), done, false)
        list(context, views, "list", id)
        if (locked) {
            message(views, R.drawable.w_ic_lock, "Locked", "Titles stay hidden.")
        } else {
            message(views, R.drawable.w_ic_check, "Nothing here", "Tap + to add a task.")
        }
        views.setOnClickPendingIntent(R.id.head, openIntent(context, "today"))
        views.setOnClickPendingIntent(R.id.empty, openIntent(context, "today"))
        views.setOnClickPendingIntent(R.id.add, openIntent(context, "add"))
    }
}

class WeekWidget : TikoWidget(R.layout.w_week) {
    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        val week = data.getJSONArray("week")
        views.removeAllViews(R.id.days)
        for (i in 0 until week.length()) {
            val day = week.getJSONObject(i)
            val column = RemoteViews(
                context.packageName,
                if (i == 0) R.layout.w_day_today else R.layout.w_day,
            )
            column.setTextViewText(R.id.letter, day.getString("letter"))
            column.setTextViewText(R.id.number, day.getString("day"))
            column.removeAllViews(R.id.bars)
            repeat(minOf(day.getInt("count"), BARS)) {
                column.addView(
                    R.id.bars,
                    RemoteViews(context.packageName, if (i == 0) R.layout.w_bar_today else R.layout.w_bar),
                )
            }
            views.addView(R.id.days, column)
        }
        views.setOnClickPendingIntent(R.id.root, openIntent(context, "plan"))
    }
}

class NextWidget : TikoWidget(R.layout.w_next) {
    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        val locked = data.getBoolean("locked")
        val next = data.optJSONObject("next")
        val today = data.getJSONObject("today")
        val meta = next?.getString("meta") ?: ""
        views.setTextViewText(R.id.time, meta.ifEmpty { "Next up" })
        show(views, R.id.bell, meta.contains(':'))
        views.setTextViewText(
            R.id.title,
            when {
                locked -> "Locked"
                next != null -> next.getString("title")
                today.getInt("total") > 0 -> "All done for today"
                else -> "A clear day"
            },
        )
        show(views, R.id.buttons, next != null)
        if (next != null) {
            val task = next.getString("id")
            views.setOnClickPendingIntent(
                R.id.finish,
                doIntent(context, "done:$task:${next.getString("on")}"),
            )
            views.setOnClickPendingIntent(R.id.open, openIntent(context, "task:$task"))
        }
        views.setOnClickPendingIntent(R.id.root, openIntent(context, "today"))
    }
}

class LeftWidget : TikoWidget(R.layout.w_left) {
    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        val today = data.getJSONObject("today")
        val done = today.getInt("done")
        val total = today.getInt("total")
        views.setProgressBar(R.id.ring, 100, if (total == 0) 0 else done * 100 / total, false)
        views.setTextViewText(R.id.number, "${total - done}")
        views.setTextViewText(R.id.label, "left today")
        views.setOnClickPendingIntent(R.id.root, openIntent(context, "today"))
    }
}

class QuickWidget : TikoWidget(R.layout.w_quick) {
    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        views.setOnClickPendingIntent(R.id.root, openIntent(context, "add"))
        views.setOnClickPendingIntent(R.id.add, openIntent(context, "add"))
        views.setOnClickPendingIntent(R.id.tomorrow, openIntent(context, "add:tomorrow"))
    }
}

class OverdueWidget : TikoWidget(R.layout.w_overdue) {
    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        val overdue = data.getJSONObject("overdue")
        val count = overdue.getInt("count")
        views.setTextViewText(R.id.count, "$count")
        views.setTextViewText(R.id.title, if (count == 0) "Nothing overdue" else "Overdue")
        views.setTextViewText(
            R.id.sub,
            if (count == 0) "You are up to date" else "Oldest from ${overdue.getString("oldest")}",
        )
        show(views, R.id.move, count > 0 && !data.getBoolean("locked"))
        views.setOnClickPendingIntent(R.id.move, doIntent(context, "catchup"))
        views.setOnClickPendingIntent(R.id.root, openIntent(context, "today"))
    }
}

class AddWidget : TikoWidget(R.layout.w_add) {
    override fun draw(context: Context, views: RemoteViews, data: JSONObject, id: Int) {
        views.setOnClickPendingIntent(R.id.root, openIntent(context, "add"))
    }
}

class AddTile : TileService() {
    override fun onClick() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(openIntent(this, "add"))
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(openApp(this, "add"))
        }
    }
}

fun openApp(context: Context, action: String): Intent =
    Intent(context, MainActivity::class.java)
        .putExtra(EXTRA_OPEN, action)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
