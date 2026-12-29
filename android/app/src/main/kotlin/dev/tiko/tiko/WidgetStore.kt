package dev.tiko.tiko

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import org.json.JSONArray
import org.json.JSONObject
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

private const val PREFS = "widget"
private const val DATA = "data"
private const val QUEUE = "queue"
private const val ALIAS = "tiko.widget"
private const val CIPHER = "AES/GCM/NoPadding"
private const val IV = 12

/**
 * What the widgets show, kept encrypted like the rest of the data, and the
 * taps that still have to reach it.
 */
object WidgetStore {
    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey(ALIAS, null) as SecretKey?)?.let { return it }
        val make = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        make.init(
            KeyGenParameterSpec.Builder(
                ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build(),
        )
        return make.generateKey()
    }

    fun save(context: Context, data: String) {
        try {
            val cipher = Cipher.getInstance(CIPHER).apply { init(Cipher.ENCRYPT_MODE, key()) }
            val sealed = cipher.iv + cipher.doFinal(data.toByteArray())
            prefs(context).edit()
                .putString(DATA, Base64.encodeToString(sealed, Base64.NO_WRAP))
                .remove("lines") // Unencrypted titles from the first widget.
                .apply()
        } catch (e: Exception) {
            // Without the key nothing is kept, rather than keeping it in the clear.
            prefs(context).edit().clear().apply()
        }
    }

    fun load(context: Context): JSONObject? = try {
        prefs(context).getString(DATA, null)?.let {
            val sealed = Base64.decode(it, Base64.NO_WRAP)
            val cipher = Cipher.getInstance(CIPHER)
            cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, sealed, 0, IV))
            JSONObject(String(cipher.doFinal(sealed, IV, sealed.size - IV)))
        }
    } catch (e: Exception) {
        null
    }

    @Synchronized
    fun queue(context: Context, action: String) {
        val all = JSONArray(prefs(context).getString(QUEUE, "[]")).put(action)
        prefs(context).edit().putString(QUEUE, all.toString()).commit()
    }

    @Synchronized
    fun take(context: Context): List<String> {
        val all = JSONArray(prefs(context).getString(QUEUE, "[]"))
        prefs(context).edit().remove(QUEUE).commit()
        return List(all.length()) { all.getString(it) }
    }

    fun listOf(context: Context, widget: Int): String =
        prefs(context).getString("list:$widget", "") ?: ""

    fun chooseList(context: Context, widget: Int, list: String) =
        prefs(context).edit().putString("list:$widget", list).apply()

    fun forget(context: Context, widgets: IntArray) {
        val edit = prefs(context).edit()
        for (id in widgets) edit.remove("list:$id")
        edit.apply()
    }

    /**
     * Shows a tap at once, before the data itself has changed. The next save
     * replaces all of this.
     */
    fun preview(context: Context, action: String) {
        val data = load(context) ?: return
        val parts = action.split(':')
        if (parts[0] == "catchup") {
            data.getJSONObject("overdue").put("count", 0)
        } else if (parts.size == 3) {
            val done = parts[0] == "done"
            val today = data.getJSONObject("today")
            val lists = data.getJSONArray("lists")
            val groups = kotlin.collections.listOf(today) +
                List(lists.length()) { lists.getJSONObject(it) }
            for (group in groups) {
                val tasks = group.getJSONArray("tasks")
                for (i in 0 until tasks.length()) {
                    val task = tasks.getJSONObject(i)
                    if (task.getString("id") == parts[1] && task.getBoolean("done") != done) {
                        task.put("done", done)
                        group.put("done", group.getInt("done") + if (done) 1 else -1)
                    }
                }
            }
            val next = data.optJSONObject("next")
            if (next != null && next.getString("id") == parts[1] && done) {
                val tasks = today.getJSONArray("tasks")
                val open = (0 until tasks.length())
                    .map { tasks.getJSONObject(it) }
                    .firstOrNull { !it.getBoolean("done") }
                data.put("next", open ?: JSONObject.NULL)
            }
        }
        save(context, data.toString())
    }
}
