package id.aegisledger.aegis_ledger

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference

class MainActivity : FlutterActivity() {
    private var alarmChannel: MethodChannel? = null

    companion object {
        @Volatile
        private var resumed: WeakReference<MainActivity>? = null

        /** Alarm fired while the app is on screen: tell Flutter directly. */
        fun deliverAlarm(active: Map<String, Any?>?) {
            val a = resumed?.get() ?: return
            if (active == null) return
            a.runOnUiThread { a.alarmChannel?.invokeMethod("onAlarm", active) }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Privacy screen: hides app content in Recents and blocks
        // screenshots/screen recording (FLAG_SECURE). Toggled from Dart.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aegis/secure_window")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setSecure" -> {
                        val on = call.argument<Boolean>("enabled") ?: false
                        runOnUiThread {
                            if (on) {
                                window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            } else {
                                window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                            }
                        }
                        result.success(on)
                    }
                    else -> result.notImplemented()
                }
            }

        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aegis/alarm")
        alarmChannel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "configure" -> {
                    @Suppress("UNCHECKED_CAST")
                    WorkAlarm.configure(this, (call.arguments as? Map<String, Any?>) ?: emptyMap())
                    result.success(null)
                }
                "test" -> {
                    WorkAlarm.scheduleTest(
                        this,
                        call.argument<String>("kind") ?: "in",
                        (call.argument<Number>("delayMs") ?: 5000).toLong(),
                        call.argument<String>("title") ?: "",
                        call.argument<String>("body") ?: "",
                    )
                    result.success(null)
                }
                "getActiveAlarm" -> result.success(WorkAlarm.active(this))
                "ring" -> {
                    WorkAlarm.cancelNotification(this)
                    result.success(WorkAlarm.Ringer.start(this))
                }
                "duck" -> {
                    WorkAlarm.Ringer.duck(call.argument<Boolean>("on") == true)
                    result.success(null)
                }
                "backgrounded" -> {
                    WorkAlarm.Ringer.stop()
                    WorkAlarm.notifyRinging(this)
                    result.success(null)
                }
                "stop" -> {
                    WorkAlarm.stop(this)
                    showOverLockScreen(false)
                    result.success(null)
                }
                "permissions" -> result.success(permissions())
                "requestPermission" -> {
                    requestPermission(call.argument<String>("which") ?: "")
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (intent?.getBooleanExtra(WorkAlarm.EXTRA_OPEN, false) == true) showOverLockScreen(true)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra(WorkAlarm.EXTRA_OPEN, false)) {
            showOverLockScreen(true)
            WorkAlarm.active(this)?.let { alarmChannel?.invokeMethod("onAlarm", it) }
        }
    }

    override fun onResume() {
        super.onResume()
        resumed = WeakReference(this)
    }

    override fun onPause() {
        if (resumed?.get() === this) resumed = null
        super.onPause()
    }

    /** While an alarm rings, the scene may appear over the lock screen. */
    private fun showOverLockScreen(on: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(on)
            setTurnScreenOn(on)
        } else {
            @Suppress("DEPRECATION")
            val flags = WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            if (on) window.addFlags(flags) else window.clearFlags(flags)
        }
    }

    private fun permissions(): Map<String, Boolean> {
        val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        val am = getSystemService(ALARM_SERVICE) as AlarmManager
        return mapOf(
            "notifications" to nm.areNotificationsEnabled(),
            "full_screen" to (Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()),
            "exact_alarm" to (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()),
        )
    }

    private fun requestPermission(which: String) {
        val pkg = Uri.parse("package:$packageName")
        try {
            when (which) {
                "notifications" ->
                    if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                    ) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4108)
                    } else {
                        startActivity(
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                        )
                    }
                "full_screen" -> if (Build.VERSION.SDK_INT >= 34) {
                    startActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, pkg))
                }
                "exact_alarm" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, pkg))
                }
            }
        } catch (_: Exception) {
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
        }
    }
}
