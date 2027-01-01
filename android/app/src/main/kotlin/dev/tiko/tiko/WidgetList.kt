package dev.tiko.tiko

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONObject

/** The rows of the Today and list widgets. */
class WidgetListService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = Rows(
        applicationContext,
        intent.getStringExtra("kind") ?: "today",
        intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, 0),
    )
}

internal class Rows(
    private val context: Context,
    private val kind: String,
    private val widget: Int,
    private val load: () -> JSONObject? = { WidgetStore.load(context) },
) : RemoteViewsService.RemoteViewsFactory {
    private var rows = emptyList<JSONObject>()

    override fun onDataSetChanged() {
        val data = load()
        val group = data?.let {
            if (kind == "today") it.getJSONObject("today") else chosenList(context, it, widget)
        }
        val tasks = group?.getJSONArray("tasks")
        rows = List(tasks?.length() ?: 0) { tasks!!.getJSONObject(it) }
        // A finished day says so instead of listing what is done.
        if (kind == "today" && rows.all { it.getBoolean("done") }) rows = emptyList()
    }

    override fun getViewAt(position: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.w_row)
        val task = rows.getOrNull(position) ?: return views
        val done = task.getBoolean("done")
        val title = task.getString("title")
        // The first thing still to do stands out.
        val strong = kind == "today" && position == 0 && !done
        fun show(id: Int, on: Boolean) =
            views.setViewVisibility(id, if (on) View.VISIBLE else View.GONE)
        show(R.id.done, done)
        show(R.id.strong, strong)
        show(R.id.open, !done && !strong)
        show(R.id.title_done, done)
        show(R.id.title_strong, strong)
        show(R.id.title, !done && !strong)
        views.setTextViewText(R.id.title, title)
        views.setTextViewText(R.id.title_strong, title)
        views.setTextViewText(R.id.title_done, struck(title))
        views.setTextViewText(R.id.meta, if (done) "" else task.getString("meta"))
        val id = task.getString("id")
        val action = (if (done) "reopen" else "done") + ":$id:" + task.getString("on")
        views.setOnClickFillInIntent(R.id.tick, Intent().putExtra("do", action))
        views.setOnClickFillInIntent(R.id.row, Intent().putExtra("open", "task:$id"))
        return views
    }

    override fun getCount() = rows.size

    override fun onCreate() {}

    override fun onDestroy() {}

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount() = 1

    override fun getItemId(position: Int) =
        rows.getOrNull(position)?.getString("id")?.hashCode()?.toLong() ?: 0L

    override fun hasStableIds() = true
}
