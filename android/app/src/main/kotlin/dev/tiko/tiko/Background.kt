package dev.tiko.tiko

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

const val CHANNEL_NAME = "tiko/device"
private const val TIMEOUT = 20_000L

/** The calls Dart makes whether or not the app is on screen. */
fun handleShared(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
    when (call.method) {
        "schedule" -> {
            Reminders.replace(
                context,
                call.argument<List<Map<String, Any>>>("notices") ?: emptyList(),
            )
            result.success(null)
        }
        "updateWidgets" -> {
            WidgetStore.save(context, call.argument<String>("data") ?: "{}")
            Widgets.renderAll(context)
            result.success(null)
        }
        "takeWidgetActions" -> result.success(WidgetStore.take(context))
        else -> return false
    }
    return true
}

/**
 * Gets Dart to apply widget taps and redraw: the running app if there is one,
 * and otherwise an engine with no screen that lives only that long.
 */
object Background {
    /** The running app's channel. */
    var app: MethodChannel? = null

    private var engine: FlutterEngine? = null
    private var again = false
    private val waiting = mutableListOf<() -> Unit>()
    private val handler = Handler(Looper.getMainLooper())
    private val timeout = Runnable { finish() }

    fun run(context: Context, done: () -> Unit = {}) {
        val running = app
        if (running != null) {
            running.invokeMethod("widgetActions", null)
            done()
            return
        }
        waiting += done
        if (engine != null) {
            // It may already have read the taps.
            again = true
            return
        }
        start(context.applicationContext)
    }

    private fun start(context: Context) {
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationComplete(context, null)
            val next = FlutterEngine(context)
            engine = next
            MethodChannel(next.dartExecutor.binaryMessenger, CHANNEL_NAME)
                .setMethodCallHandler { call, result ->
                    if (!handleShared(context, call, result)) {
                        when (call.method) {
                            "widgetDone" -> {
                                result.success(null)
                                handler.post { finish(context) }
                            }
                            else -> result.notImplemented()
                        }
                    }
                }
            next.dartExecutor.executeDartEntrypoint(
                DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(),
                    "package:tiko/app/background.dart",
                    "widgetMain",
                ),
            )
            handler.postDelayed(timeout, TIMEOUT)
        } catch (e: Exception) {
            // The taps stay queued for the next start of the app.
            finish()
        }
    }

    private fun finish(context: Context? = null) {
        handler.removeCallbacks(timeout)
        engine?.destroy()
        engine = null
        // The app opened meanwhile, and has to read what was written.
        app?.invokeMethod("reload", null)
        if (again && context != null) {
            again = false
            start(context)
            return
        }
        again = false
        waiting.forEach { it() }
        waiting.clear()
    }
}

/** Redraws after midnight, when the app may well be closed. */
class WidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        Background.run(context) { pending.finish() }
    }

    companion object {
        fun atMidnight(context: Context) {
            val at = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_MONTH, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 1)
                set(Calendar.SECOND, 0)
            }
            // Does not wake a sleeping phone; it runs when next awake.
            context.getSystemService(AlarmManager::class.java).set(
                AlarmManager.RTC,
                at.timeInMillis,
                PendingIntent.getBroadcast(
                    context,
                    0,
                    Intent(context, WidgetRefreshReceiver::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
        }
    }
}
