package dev.tiko.tiko

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.View
import android.view.ViewGroup
import android.widget.BaseAdapter
import android.widget.FrameLayout
import android.widget.ListView
import android.widget.RemoteViews
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.GraphicsMode
import java.io.File

/**
 * WGT-8, as far as it goes without a phone: every widget is put through
 * Android's own RemoteViews, which refuses a layout a home screen would, and
 * drawn to build/widgets/ to be looked at.
 */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class WidgetRenderTest {
    private fun task(id: String, title: String, meta: String = "", done: Boolean = false) =
        JSONObject().put("id", id).put("on", "2026-12-28").put("title", title)
            .put("meta", meta).put("done", done)

    private fun group(name: String, vararg tasks: JSONObject) = JSONObject()
        .put("id", "").put("name", name)
        .put("done", tasks.count { it.getBoolean("done") })
        .put("total", tasks.size)
        .put("tasks", JSONArray(tasks.toList()))

    private fun data(state: String): JSONObject {
        val tasks = when (state) {
            "empty" -> arrayOf()
            "done" -> arrayOf(task("a", "Water the plants", done = true))
            else -> arrayOf(
                task("a", "Send the project report", "10:00"),
                task("b", "Call the dentist about the appointment next week", "18:00"),
                task("c", "Buy groceries", "Home"),
                task("d", "Water the plants", done = true),
            )
        }
        val locked = state == "locked"
        val today = group("Today", *tasks)
        if (locked) today.put("tasks", JSONArray())
        val week = JSONArray()
        listOf(4, 2, 9, 1, 3, 0, 2).forEachIndexed { i, count ->
            week.put(
                JSONObject().put("letter", "MTWTFSS".substring(i, i + 1))
                    .put("day", listOf(28, 29, 30, 31, 1, 2, 3)[i].toString())
                    .put("count", count),
            )
        }
        return JSONObject()
            .put("locked", locked).put("day", "28").put("weekday", "Monday")
            .put("today", today)
            .put(
                "next",
                if (locked || tasks.none { !it.getBoolean("done") }) JSONObject.NULL else tasks[0],
            )
            .put(
                "overdue",
                JSONObject().put("count", if (state == "empty") 0 else 3).put("oldest", "Thu 24 Dec"),
            )
            .put("week", week)
            .put(
                "lists",
                if (locked) JSONArray() else JSONArray().put(
                    group(
                        "Groceries",
                        task("e", "Oat milk"),
                        task("f", "Coffee beans"),
                        task("g", "Bread", done = true),
                    ),
                ),
            )
    }

    private val sizes = mapOf(
        TodayWidget() to (358 to 290),
        ListWidget() to (358 to 290),
        WeekWidget() to (358 to 172),
        NextWidget() to (172 to 172),
        LeftWidget() to (172 to 172),
        QuickWidget() to (358 to 80),
        OverdueWidget() to (358 to 80),
        AddWidget() to (80 to 80),
    )

    private fun layout(widget: TikoWidget) = when (widget) {
        is TodayWidget -> R.layout.w_today
        is ListWidget -> R.layout.w_list
        is WeekWidget -> R.layout.w_week
        is NextWidget -> R.layout.w_next
        is LeftWidget -> R.layout.w_left
        is QuickWidget -> R.layout.w_quick
        is OverdueWidget -> R.layout.w_overdue
        else -> R.layout.w_add
    }

    /** What a home screen would fill the list with. */
    private fun fill(context: Context, list: ListView, rows: Rows) {
        rows.onDataSetChanged()
        list.adapter = object : BaseAdapter() {
            override fun getCount() = rows.count
            override fun getItem(i: Int) = i
            override fun getItemId(i: Int) = i.toLong()
            override fun getView(i: Int, old: View?, parent: ViewGroup) =
                rows.getViewAt(i).apply(context, parent)
        }
    }

    private fun draw(context: Context, widget: TikoWidget, data: JSONObject): View {
        val (w, h) = sizes.entries.first { it.key.javaClass == widget.javaClass }.value
        val views = RemoteViews(context.packageName, layout(widget))
        widget.draw(context, views, data, 1)
        val host = FrameLayout(context)
        val view = views.apply(context, host)
        val density = context.resources.displayMetrics.density
        host.addView(view, (w * density).toInt(), (h * density).toInt())
        val list = view.findViewById<ListView>(R.id.list)
        if (list != null) {
            val kind = if (widget is TodayWidget) "today" else "list"
            fill(context, list, Rows(context, kind, 1) { data })
            list.emptyView = view.findViewById(R.id.empty)
        }
        fun exactly(dp: Int) =
            View.MeasureSpec.makeMeasureSpec((dp * density).toInt(), View.MeasureSpec.EXACTLY)
        repeat(2) {
            host.measure(exactly(w), exactly(h))
            host.layout(0, 0, host.measuredWidth, host.measuredHeight)
        }
        return host
    }

    private fun save(view: View, name: String) {
        val bitmap = Bitmap.createBitmap(view.width, view.height, Bitmap.Config.ARGB_8888)
        view.draw(Canvas(bitmap))
        val file = File("build/widgets/$name.png")
        file.parentFile!!.mkdirs()
        file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
    }

    private fun texts(view: View): List<String> = when {
        view.visibility != View.VISIBLE -> emptyList()
        view is TextView -> listOf(view.text.toString())
        view is ViewGroup -> (0 until view.childCount).flatMap { texts(view.getChildAt(it)) }
        else -> emptyList()
    }

    @Test
    fun everyWidgetDrawsInEveryState() {
        for (mode in listOf("notnight", "night")) {
            RuntimeEnvironment.setQualifiers("+$mode-xhdpi")
            val context: Context = RuntimeEnvironment.getApplication()
            for (state in listOf("busy", "done", "empty", "locked")) {
                for (widget in sizes.keys) {
                    val view = draw(context, widget, data(state))
                    save(view, "$mode-$state-${widget.javaClass.simpleName}")
                    if (state == "locked") {
                        val shown = texts(view).joinToString(" ")
                        assertTrue(shown, "report" !in shown && "Groceries" !in shown)
                    }
                }
            }
        }
    }

    @Test
    fun theStatesSayWhatTheyShould() {
        val context: Context = RuntimeEnvironment.getApplication()
        fun shown(widget: TikoWidget, state: String) = texts(draw(context, widget, data(state)))
        assertTrue("Send the project report" in shown(TodayWidget(), "busy"))
        assertTrue("All done for today" in shown(TodayWidget(), "done"))
        assertTrue("A clear day" in shown(TodayWidget(), "empty"))
        assertTrue("Locked" in shown(TodayWidget(), "locked"))
        assertTrue("Oat milk" in shown(ListWidget(), "busy"))
        assertTrue("Nothing overdue" in shown(OverdueWidget(), "empty"))
        assertTrue("Move to today" !in shown(OverdueWidget(), "locked"))
        assertTrue("Done" !in shown(NextWidget(), "done"))
        assertEquals("3", shown(LeftWidget(), "busy").first())
    }
}
