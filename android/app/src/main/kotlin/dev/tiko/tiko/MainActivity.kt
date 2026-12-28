package dev.tiko.tiko

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.Bundle
import android.view.HapticFeedbackConstants
import android.os.CancellationSignal
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

private const val SAVE = 41
private const val OPEN = 42
private const val NOTIFY = 43
const val EXTRA_OPEN = "open"
private const val MAX_BYTES = 20 * 1024 * 1024
private const val PICK = 44
private const val MAX_SHARED = 500

class MainActivity : FlutterActivity() {
    // The one file request waiting for the picker to return.
    private var pending: MethodChannel.Result? = null
    private var pendingBytes: ByteArray? = null
    private var pendingNotify: MethodChannel.Result? = null
    private var launchAction: String? = null

    private val sounds by lazy { Sounds(this) }

    private fun touch(pattern: String) {
        val modern = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R
        // The view honours the system's touch feedback setting.
        window.decorView.performHapticFeedback(
            when (pattern) {
                "tick" -> HapticFeedbackConstants.CLOCK_TICK
                "confirm" ->
                    if (modern) HapticFeedbackConstants.CONFIRM
                    else HapticFeedbackConstants.VIRTUAL_KEY
                "reject" ->
                    if (modern) HapticFeedbackConstants.REJECT
                    else HapticFeedbackConstants.LONG_PRESS
                "heavy", "longPress" -> HapticFeedbackConstants.LONG_PRESS
                else -> HapticFeedbackConstants.VIRTUAL_KEY
            },
        )
    }

    override fun onStart() {
        super.onStart()
        sounds.resume()
    }

    override fun onStop() {
        sounds.pause()
        super.onStop()
    }

    override fun onDestroy() {
        sounds.release()
        super.onDestroy()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Loaded early so the first cue is not lost.
        sounds
        if (savedInstanceState == null) launchAction = actionOf(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        actionOf(intent)?.let { launchAction = it }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode != NOTIFY) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
            return
        }
        pendingNotify?.success(
            grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED,
        )
        pendingNotify = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tiko/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareText" -> {
                        val send = Intent(Intent.ACTION_SEND)
                            .setType("text/plain")
                            .putExtra(Intent.EXTRA_TEXT, call.argument<String>("text"))
                        startActivity(Intent.createChooser(send, null))
                        result.success(null)
                    }
                    "feedback" -> {
                        call.argument<String>("sound")?.let { sounds.play(it) }
                        call.argument<String>("touch")?.let { touch(it) }
                        result.success(null)
                    }
                    "ambient" -> {
                        sounds.ambient(call.argument<Boolean>("on") == true)
                        result.success(null)
                    }
                    "openLink" -> {
                        val uri = android.net.Uri.parse(call.argument<String>("url") ?: "")
                        if (uri.scheme in listOf("http", "https", "mailto")) {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, uri))
                            } catch (e: android.content.ActivityNotFoundException) {
                                // Nothing on the phone opens it.
                            }
                        }
                        result.success(null)
                    }
                    "setSecure" -> {
                        if (call.argument<Boolean>("on") == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                    "biometricsAvailable" -> result.success(biometricsAvailable())
                    "authenticate" ->
                        authenticate(call.argument<String>("reason") ?: "Unlock", result)
                    "saveFile" -> pick(
                        result,
                        Intent(Intent.ACTION_CREATE_DOCUMENT)
                            .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")),
                        SAVE,
                        call.argument<ByteArray>("bytes"),
                    )
                    "openFile" ->
                        pick(result, Intent(Intent.ACTION_OPEN_DOCUMENT), OPEN, null)
                    "pickFile" ->
                        pick(result, Intent(Intent.ACTION_OPEN_DOCUMENT), PICK, null)
                    "takeLaunchAction" -> {
                        result.success(launchAction)
                        launchAction = null
                    }
                    "requestNotifications" -> when {
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                            PackageManager.PERMISSION_GRANTED -> result.success(true)
                        pendingNotify != null -> result.success(false)
                        else -> {
                            pendingNotify = result
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                NOTIFY,
                            )
                        }
                    }
                    "schedule" -> {
                        Reminders.replace(
                            this,
                            call.argument<List<Map<String, Any>>>("notices") ?: emptyList(),
                        )
                        result.success(null)
                    }
                    "updateWidget" -> {
                        TodayWidget.update(this, call.argument<String>("lines") ?: "")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun nameOf(uri: android.net.Uri): String {
        val columns = arrayOf(android.provider.OpenableColumns.DISPLAY_NAME)
        contentResolver.query(uri, columns, null, null, null)?.use {
            if (it.moveToFirst()) return it.getString(0) ?: "file"
        }
        return "file"
    }

    /** What a shortcut, widget, tile or another app's share asked for. */
    private fun actionOf(intent: Intent?): String? {
        if (intent == null) return null
        if (intent.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            val text = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
            return text?.takeIf { it.isNotEmpty() }?.let { "share:" + it.take(MAX_SHARED) }
        }
        return intent.getStringExtra(EXTRA_OPEN)
    }

    private fun pick(
        result: MethodChannel.Result,
        intent: Intent,
        code: Int,
        bytes: ByteArray?,
    ) {
        if (pending != null) {
            result.error("busy", "A file is already being chosen", null)
            return
        }
        pending = result
        pendingBytes = bytes
        try {
            startActivityForResult(
                intent.addCategory(Intent.CATEGORY_OPENABLE).setType("*/*"),
                code,
            )
        } catch (e: android.content.ActivityNotFoundException) {
            // Cleared first: Android still sends a cancel afterwards.
            pending = null
            pendingBytes = null
            result.error("file", "No app on this phone can choose files", null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE && requestCode != OPEN && requestCode != PICK) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = pending ?: return
        val bytes = pendingBytes
        pending = null
        pendingBytes = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(if (requestCode == SAVE) false else null)
            return
        }
        try {
            if (requestCode == SAVE) {
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(bytes!!) }
                result.success(true)
            } else {
                contentResolver.openInputStream(uri)!!.use { input ->
                    val out = ByteArrayOutputStream()
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        out.write(buffer, 0, n)
                        require(out.size() <= MAX_BYTES) { "too large" }
                    }
                    if (requestCode == PICK) {
                        result.success(
                            mapOf("name" to nameOf(uri), "bytes" to out.toByteArray()),
                        )
                    } else {
                        result.success(out.toByteArray())
                    }
                }
            }
        } catch (e: Exception) {
            result.error("file", "The file could not be read or written", null)
        }
    }

    private fun biometricsAvailable(): Boolean = when {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q ->
            getSystemService(BiometricManager::class.java)
                .canAuthenticate() == BiometricManager.BIOMETRIC_SUCCESS
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.P ->
            packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)
        else -> false
    }

    private fun authenticate(reason: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            result.success(false)
            return
        }
        var answered = false
        fun answer(ok: Boolean) {
            if (!answered) result.success(ok)
            answered = true
        }
        BiometricPrompt.Builder(this)
            .setTitle(reason)
            .setNegativeButton("Use PIN", mainExecutor) { _, _ -> answer(false) }
            .build()
            .authenticate(
                CancellationSignal(),
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        r: BiometricPrompt.AuthenticationResult
                    ) = answer(true)

                    override fun onAuthenticationError(code: Int, message: CharSequence) =
                        answer(false)
                },
            )
    }
}
