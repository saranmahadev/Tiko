package dev.tiko.tiko

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle

/**
 * Where every widget tap lands. It draws nothing: it opens the app, or notes
 * what was asked and leaves the home screen where it was.
 */
class WidgetTapActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        intent.getStringExtra("open")?.let { startActivity(openApp(this, it)) }
        intent.getStringExtra("do")?.let {
            WidgetStore.queue(this, it)
            WidgetStore.preview(this, it)
            Widgets.renderAll(this)
            Background.run(applicationContext)
        }
        finish()
    }
}

/** Asks which list a list widget shows. */
class ListConfigActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setResult(RESULT_CANCELED)
        val widget = intent.getIntExtra(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        )
        val lists = WidgetStore.load(this)?.getJSONArray("lists")
        val count = lists?.length() ?: 0
        // Nothing to choose while locked or before the first start.
        if (widget == AppWidgetManager.INVALID_APPWIDGET_ID || count == 0) {
            done(widget, "")
            return
        }
        val all = List(count) { lists!!.getJSONObject(it) }
        AlertDialog.Builder(this)
            .setTitle(R.string.widget_list)
            .setItems(all.map { it.getString("name") }.toTypedArray()) { _, i ->
                done(widget, all[i].getString("id"))
            }
            .setOnCancelListener { finish() }
            .show()
    }

    private fun done(widget: Int, list: String) {
        WidgetStore.chooseList(this, widget, list)
        Widgets.renderAll(this)
        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widget))
        finish()
    }
}
