package id.aegisledger.aegis_ledger

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import java.util.Calendar

/**
 * Work attendance alarm (clock-in / clock-out).
 *
 * - Scheduling: AlarmManager.setAlarmClock (exact, allowed in Doze). The
 *   next time is computed here from the stored config, so alarms survive
 *   reboots and app restarts without running Dart.
 * - Firing: an insistent, full-screen notification (keeps ringing until it
 *   is opened or dismissed; opens the app over the lock screen).
 * - In the app: the Flutter scene takes over and asks [Ringer] to loop the
 *   alarm sound, or only vibrate when the phone is on silent/vibrate.
 */
object WorkAlarm {
    private const val PREFS = "aegis_work_alarm"
    const val ACTION_FIRE = "id.aegisledger.aegis_ledger.WORK_ALARM"
    const val EXTRA_OPEN = "aegis_alarm"
    private const val CHANNEL_SOUND = "work_alarm_sound"
    private const val CHANNEL_VIBRATE = "work_alarm_vibrate"
    private const val NOTIFICATION_ID = 4108
    private val KINDS = listOf("in", "out")
    private val PATTERN = longArrayOf(0, 700, 500, 700, 1200)

    private fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    // ------------------------------------------------------------- config

    fun configure(ctx: Context, args: Map<String, Any?>) {
        val e = prefs(ctx).edit()
        e.putBoolean("enabled", args["enabled"] == true)
        @Suppress("UNCHECKED_CAST")
        val days = (args["workdays"] as? List<Any?>)?.mapNotNull { (it as? Number)?.toInt() } ?: emptyList()
        e.putString("workdays", days.joinToString(","))
        for (k in KINDS) {
            e.putBoolean("${k}Enabled", args["${k}Enabled"] == true)
            e.putInt("${k}Minutes", (args["${k}Minutes"] as? Number)?.toInt() ?: 0)
            e.putString("${k}Title", args["${k}Title"] as? String ?: "")
            e.putString("${k}Body", args["${k}Body"] as? String ?: "")
        }
        e.apply()
        scheduleAll(ctx)
    }

    /** ISO weekday (1 = Monday … 7 = Sunday) of a Calendar. */
    private fun iso(c: Calendar) = ((c.get(Calendar.DAY_OF_WEEK) + 5) % 7) + 1

    /** Next trigger strictly after [now] on a workday (minutes may be < 0 or ≥ 1440). */
    fun nextTrigger(now: Long, minutes: Int, days: Set<Int>): Long? {
        if (days.isEmpty()) return null
        for (d in -1..8) {
            val c = Calendar.getInstance()
            c.timeInMillis = now
            c.add(Calendar.DAY_OF_YEAR, d)
            c.set(Calendar.HOUR_OF_DAY, 0)
            c.set(Calendar.MINUTE, 0)
            c.set(Calendar.SECOND, 0)
            c.set(Calendar.MILLISECOND, 0)
            if (iso(c) !in days) continue
            c.add(Calendar.MINUTE, minutes)
            if (c.timeInMillis > now) return c.timeInMillis
        }
        return null
    }

    private fun requestCode(kind: String, test: Boolean) = if (test) 3 else if (kind == "in") 1 else 2

    private fun firePending(ctx: Context, kind: String, test: Boolean): PendingIntent =
        PendingIntent.getBroadcast(
            ctx, requestCode(kind, test),
            Intent(ctx, AlarmReceiver::class.java).setAction(ACTION_FIRE)
                .putExtra("kind", kind).putExtra("test", test),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun openPending(ctx: Context): PendingIntent =
        PendingIntent.getActivity(
            ctx, 10,
            Intent(ctx, MainActivity::class.java)
                .putExtra(EXTRA_OPEN, true)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    fun scheduleAll(ctx: Context) {
        val p = prefs(ctx)
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val days = p.getString("workdays", "")!!.split(",").mapNotNull { it.toIntOrNull() }.toSet()
        for (k in KINDS) {
            val pi = firePending(ctx, k, false)
            am.cancel(pi)
            if (!p.getBoolean("enabled", false) || !p.getBoolean("${k}Enabled", false)) continue
            val at = nextTrigger(System.currentTimeMillis(), p.getInt("${k}Minutes", 0), days) ?: continue
            setExact(ctx, am, at, pi)
        }
    }

    fun scheduleTest(ctx: Context, kind: String, delayMs: Long, title: String, body: String) {
        prefs(ctx).edit().putString("testTitle", title).putString("testBody", body).putString("testKind", kind).apply()
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        setExact(ctx, am, System.currentTimeMillis() + delayMs, firePending(ctx, kind, true))
    }

    private fun setExact(ctx: Context, am: AlarmManager, at: Long, pi: PendingIntent) {
        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()) {
                am.setAlarmClock(AlarmManager.AlarmClockInfo(at, openPending(ctx)), pi)
                return
            }
        } catch (_: SecurityException) {
        }
        // No exact-alarm permission: still ring, possibly a few minutes late.
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
    }

    // ------------------------------------------------------------- firing

    fun onFire(ctx: Context, kind: String, test: Boolean) {
        val now = System.currentTimeMillis()
        prefs(ctx).edit()
            .putString("activeKind", kind).putLong("activeAt", now).putBoolean("activeTest", test)
            .apply()
        notifyRinging(ctx)
        if (!test) scheduleAll(ctx)
        MainActivity.deliverAlarm(active(ctx))
    }

    fun active(ctx: Context): Map<String, Any?>? {
        val p = prefs(ctx)
        val kind = p.getString("activeKind", null) ?: return null
        return mapOf("kind" to kind, "firedAt" to p.getLong("activeAt", 0L), "test" to p.getBoolean("activeTest", false))
    }

    /** Insistent full-screen notification for the active alarm. */
    fun notifyRinging(ctx: Context) {
        val a = active(ctx) ?: return
        val p = prefs(ctx)
        val kind = a["kind"] as String
        val test = a["test"] == true
        val title = (if (test) p.getString("testTitle", null) else p.getString("${kind}Title", null))
            ?.takeIf { it.isNotBlank() } ?: if (kind == "in") "Waktunya absen masuk!" else "Waktunya absen pulang!"
        val body = (if (test) p.getString("testBody", null) else p.getString("${kind}Body", null)) ?: ""
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val silent = vibrateOnly(ctx)
        ensureChannels(ctx, nm)
        val open = openPending(ctx)
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(ctx, if (silent) CHANNEL_VIBRATE else CHANNEL_SOUND)
        } else {
            Notification.Builder(ctx).setPriority(Notification.PRIORITY_MAX).also {
                if (!silent) it.setSound(alarmUri(), AudioManager.STREAM_ALARM)
                it.setVibrate(PATTERN)
            }
        }
        b.setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(open)
            .setFullScreenIntent(open, true)
        val n = b.build()
        n.flags = n.flags or Notification.FLAG_INSISTENT
        try {
            nm.notify(NOTIFICATION_ID, n)
        } catch (_: SecurityException) {
            // Notifications not allowed: the alarm still opens the app if it can.
        }
    }

    fun cancelNotification(ctx: Context) {
        (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIFICATION_ID)
    }

    fun stop(ctx: Context) {
        Ringer.stop()
        cancelNotification(ctx)
        prefs(ctx).edit().remove("activeKind").remove("activeAt").remove("activeTest").apply()
    }

    private fun alarmUri(): Uri =
        RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

    private val alarmAttributes: AudioAttributes =
        AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

    private fun ensureChannels(ctx: Context, nm: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        if (nm.getNotificationChannel(CHANNEL_SOUND) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_SOUND, "Alarm absen kerja", NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "Berbunyi sampai kamu membukanya."
                    setSound(alarmUri(), alarmAttributes)
                    enableVibration(true)
                    vibrationPattern = PATTERN
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                },
            )
        }
        if (nm.getNotificationChannel(CHANNEL_VIBRATE) == null) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL_VIBRATE, "Alarm absen kerja (getar)", NotificationManager.IMPORTANCE_HIGH).apply {
                    description = "Dipakai saat HP dalam mode senyap atau getar."
                    setSound(null, null)
                    enableVibration(true)
                    vibrationPattern = PATTERN
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                },
            )
        }
    }

    /** Silent or vibrate ringer mode → vibrate instead of ringing. */
    fun vibrateOnly(ctx: Context): Boolean {
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        return am.ringerMode != AudioManager.RINGER_MODE_NORMAL
    }

    // ------------------------------------------------------------ ringing

    /** Looping alarm sound + vibration while the in-app scene is shown. */
    object Ringer {
        private var player: MediaPlayer? = null
        private var vibrator: Vibrator? = null

        fun start(ctx: Context): Boolean {
            stop()
            val silent = vibrateOnly(ctx)
            if (!silent) {
                try {
                    player = MediaPlayer().apply {
                        setAudioAttributes(alarmAttributes)
                        setDataSource(ctx, alarmUri())
                        isLooping = true
                        prepare()
                        start()
                    }
                } catch (_: Exception) {
                    player = null
                }
            }
            val v = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                (ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                ctx.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            vibrator = v
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                @Suppress("DEPRECATION")
                v.vibrate(VibrationEffect.createWaveform(PATTERN, 0), alarmAttributes)
            } else {
                @Suppress("DEPRECATION")
                v.vibrate(PATTERN, 0)
            }
            return silent
        }

        /** Pauses the tone while the character speaks (vibration goes on). */
        fun duck(on: Boolean) {
            try {
                val p = player ?: return
                if (on && p.isPlaying) p.pause() else if (!on && !p.isPlaying) p.start()
            } catch (_: Exception) {
            }
        }

        fun stop() {
            try {
                player?.stop()
                player?.release()
            } catch (_: Exception) {
            }
            player = null
            vibrator?.cancel()
            vibrator = null
        }
    }
}

/** AlarmManager → ring. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (intent.action != WorkAlarm.ACTION_FIRE) return
        WorkAlarm.onFire(ctx, intent.getStringExtra("kind") ?: "in", intent.getBooleanExtra("test", false))
    }
}

/** Reboot, clock or time-zone change, app update → reschedule. */
class AlarmRescheduleReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        WorkAlarm.scheduleAll(ctx)
    }
}
