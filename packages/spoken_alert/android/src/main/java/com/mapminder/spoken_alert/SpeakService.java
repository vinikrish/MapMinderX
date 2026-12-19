package com.mapminder.spoken_alert;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.IBinder;

/**
 * Short foreground service that speaks one date/time reminder. Android 17
 * ignores audio focus requests from background apps without a foreground
 * service, and without focus Android Auto does not play the speech.
 */
public class SpeakService extends Service {
    private static final String CHANNEL_ID = "mapminder_speaking";
    private static final int NOTIFICATION_ID = 938131;
    private static final String EXTRA_TEXT = "text";
    private static final String EXTRA_AS_CALL = "asCall";

    static void start(Context context, String text, boolean asCall) {
        Intent i = new Intent(context, SpeakService.class);
        i.putExtra(EXTRA_TEXT, text);
        i.putExtra(EXTRA_AS_CALL, asCall);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(i);
        } else {
            context.startService(i);
        }
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        Notification n = buildNotification();
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(NOTIFICATION_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK);
            } else {
                startForeground(NOTIFICATION_ID, n);
            }
        } catch (RuntimeException e) {
            // Not allowed to be a foreground service: still try to speak.
        }
        String text = intent == null ? null : intent.getStringExtra(EXTRA_TEXT);
        if (text == null || text.trim().isEmpty()) {
            stopSelfSafely(startId);
            return START_NOT_STICKY;
        }
        boolean asCall = intent != null && intent.getBooleanExtra(EXTRA_AS_CALL, false);
        Speaker.speak(getApplicationContext(), text, asCall,
                (focus, route, code, message) -> stopSelfSafely(startId));
        return START_NOT_STICKY;
    }

    private void stopSelfSafely(int startId) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE);
        } else {
            stopForeground(true);
        }
        stopSelf(startId);
    }

    private Notification buildNotification() {
        NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm != null) {
            NotificationChannel ch = new NotificationChannel(CHANNEL_ID, "Speaking reminders",
                    NotificationManager.IMPORTANCE_LOW);
            ch.setShowBadge(false);
            nm.createNotificationChannel(ch);
        }
        int icon = getResources().getIdentifier("ic_stat_mapminder", "drawable", getPackageName());
        if (icon == 0) icon = android.R.drawable.ic_lock_idle_alarm;
        Notification.Builder b = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                ? new Notification.Builder(this, CHANNEL_ID)
                : new Notification.Builder(this);
        return b.setSmallIcon(icon)
                .setContentTitle("Map Minder")
                .setContentText("Speaking a reminder")
                .setOngoing(true)
                .build();
    }

    @Override
    public IBinder onBind(Intent intent) { return null; }
}
