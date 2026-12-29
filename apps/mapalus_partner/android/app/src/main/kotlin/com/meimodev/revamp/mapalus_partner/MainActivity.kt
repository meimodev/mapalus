package com.meimodev.revamp.mapalus_partner

import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/// Shows over the lock screen for an order alarm only, and until it is answered: the rest of the app
/// has customers and money in it. ADR-0017.
class MainActivity : FlutterActivity() {
    /// Hides what the app was showing until the alarm is drawn.
    private var cover: View? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        showAlarm(intent)
    }

    override fun onNewIntent(intent: Intent) {
        showAlarm(intent)
        super.onNewIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mapalus/order_alarm")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shown" -> {
                        uncover()
                        result.success(null)
                    }
                    "leave" -> {
                        overLockScreen(false)
                        uncover()
                        result.success(null)
                    }
                    "unlock" -> unlock {
                        overLockScreen(false)
                        result.success(null)
                    }
                    "isAllowed" -> {
                        val notifications = getSystemService(NotificationManager::class.java)
                        result.success(
                            notifications.areNotificationsEnabled() &&
                                (Build.VERSION.SDK_INT < 34 || notifications.canUseFullScreenIntent()),
                        )
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun showAlarm(intent: Intent) {
        // The action and extra of flutter_local_notifications, for its full-screen notification too.
        if (intent.action != "SELECT_NOTIFICATION") return
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        val payload = intent.getStringExtra("payload") ?: return
        val type = runCatching { JSONObject(payload).optString("type") }.getOrNull()
        if (type != "order_alarm" && type != "shop_alarm") return
        if (!getSystemService(KeyguardManager::class.java).isKeyguardLocked) return
        if (cover == null) {
            cover = View(this).apply { setBackgroundColor(Color.BLACK) }
            addContentView(
                cover,
                ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT),
            )
        }
        overLockScreen(true)
    }

    private fun uncover() {
        cover?.let { (it.parent as? ViewGroup)?.removeView(it) }
        cover = null
    }

    private fun overLockScreen(show: Boolean) {
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(show)
            setTurnScreenOn(show)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (show) window.addFlags(flags) else window.clearFlags(flags)
        }
        val awake = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (show) window.addFlags(awake) else window.clearFlags(awake)
    }

    /// Asks for the PIN or pattern. [done] runs in any case; without it the lock screen covers the app.
    private fun unlock(done: () -> Unit) {
        val keyguard = getSystemService(KeyguardManager::class.java)
        if (Build.VERSION.SDK_INT < 26 || !keyguard.isKeyguardLocked) return done()
        keyguard.requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
            override fun onDismissSucceeded() = done()
            override fun onDismissCancelled() = done()
            override fun onDismissError() = done()
        })
    }
}
