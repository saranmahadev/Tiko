package dev.tiko.tiko

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool

/** Cue sounds, silent with the phone, and the looping focus sound. */
class Sounds(private val context: Context) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val pool = SoundPool.Builder()
        .setMaxStreams(2)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build(),
        )
        .build()

    // Named one by one so resource shrinking keeps them.
    private val cues = mapOf(
        "add" to R.raw.add,
        "complete" to R.raw.complete,
        "all_done" to R.raw.all_done,
        "delete" to R.raw.delete,
        "undo" to R.raw.undo,
        "drop" to R.raw.drop,
        "snooze" to R.raw.snooze,
        "start" to R.raw.start,
        "finish" to R.raw.finish,
        "error" to R.raw.error,
    ).mapValues { pool.load(context, it.value, 1) }

    private var loop: MediaPlayer? = null

    fun play(name: String) {
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return
        cues[name]?.let { pool.play(it, 1f, 1f, 1, 0, 1f) }
    }

    fun ambient(on: Boolean) {
        loop?.release()
        loop = if (on) {
            MediaPlayer.create(context, R.raw.ambient)?.apply {
                isLooping = true
                start()
            }
        } else {
            null
        }
    }

    fun pause() {
        loop?.pause()
    }

    fun resume() {
        loop?.start()
    }

    fun release() {
        ambient(false)
        pool.release()
    }
}
