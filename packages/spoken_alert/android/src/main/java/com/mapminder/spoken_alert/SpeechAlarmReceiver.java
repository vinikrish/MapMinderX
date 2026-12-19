package com.mapminder.spoken_alert;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.util.Log;

import org.json.JSONObject;

/** Fires at a date/time reminder and speaks it (see SpeechSchedule). */
public class SpeechAlarmReceiver extends BroadcastReceiver {
    private static final String TAG = "SpokenAlertReceiver";

    @Override
    public void onReceive(Context context, Intent intent) {
        int id = intent.getIntExtra(SpeechSchedule.EXTRA_ID, -1);
        JSONObject item = SpeechSchedule.takeForFire(context, id);
        if (item == null) return;
        String text = item.optString("text", "");
        if (text.trim().isEmpty()) return;
        if (item.optBoolean("carOnly") && !Speaker.isCarAudioConnected(context)) {
            Log.i(TAG, "Not speaking: no car or Bluetooth audio connected.");
            return;
        }
        // Android 17 only allows background audio (focus) for apps running a
        // foreground service; an exact alarm may start one from the background.
        try {
            SpeakService.start(context, text, item.optBoolean("asCall"));
        } catch (RuntimeException e) {
            Log.w(TAG, "Could not start the speaking service; speaking directly", e);
            final PendingResult pending = goAsync();
            Speaker.speak(context.getApplicationContext(), text, item.optBoolean("asCall"),
                    (focus, route, code, message) -> pending.finish());
        }
    }
}
