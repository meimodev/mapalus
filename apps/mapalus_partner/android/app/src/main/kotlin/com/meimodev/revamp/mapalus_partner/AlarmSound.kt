package com.meimodev.revamp.mapalus_partner

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log

/// Gets the same push as Firebase does, also while the app is closed.
class AlarmSoundReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val type = intent.getStringExtra("type")
        if (type == "order_alarm" || type == "shop_alarm") AlarmSound.follow(context.applicationContext)
    }
}

/// The sound of the order alarm on a phone set to vibrate: Samsung keeps a notification silent then,
/// even one on the alarm volume. Follows the notification, so whatever ends that ends the sound.
/// ADR-0017.
private object AlarmSound {
    private val main = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var pushedAt = 0L
    private var shownAt = 0L

    fun follow(context: Context) {
        main.removeCallbacksAndMessages(null)
        pushedAt = SystemClock.elapsedRealtime()
        shownAt = 0
        check(context)
    }

    private fun check(context: Context) {
        val now = SystemClock.elapsedRealtime()
        val notifications = context.getSystemService(NotificationManager::class.java).activeNotifications
        if (notifications.any { it.notification.category == "alarm" }) {
            if (shownAt == 0L) shownAt = now
            // First the time for Android to sound it, as it does on other phones.
            if (player == null && now - shownAt >= 2_000 && isNeeded(context)) play(context)
        } else {
            stop()
            // The app may still be starting, to show it.
            if (shownAt != 0L || now - pushedAt > 20_000) return
        }
        main.postDelayed({ check(context) }, 500)
    }

    private fun isNeeded(context: Context): Boolean {
        val audio = context.getSystemService(AudioManager::class.java)
        return audio.ringerMode == AudioManager.RINGER_MODE_VIBRATE &&
            audio.mode == AudioManager.MODE_NORMAL && // not in a call
            Build.VERSION.SDK_INT >= 26 && // older ones do not say what is playing
            audio.activePlaybackConfigurations.none { it.audioAttributes.usage == AudioAttributes.USAGE_ALARM }
    }

    private fun play(context: Context) {
        val sound = MediaPlayer()
        player = sound
        try {
            sound.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build())
            context.resources.openRawResourceFd(R.raw.order_alarm).use { sound.setDataSource(it) }
            // Not isLooping: if Android freezes the app, that would never end.
            sound.setOnCompletionListener { it.start() }
            sound.prepare()
            sound.start()
        } catch (e: Exception) {
            Log.w("AlarmSound", "no alarm sound", e) // it still vibrates
        }
    }

    private fun stop() {
        player?.release()
        player = null
    }
}
