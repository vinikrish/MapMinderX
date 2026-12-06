package com.mapminder.spoken_alert;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Alarms are cleared by reboots and app updates; re-create them. */
public class SpeechBootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        SpeechSchedule.restore(context);
    }
}
