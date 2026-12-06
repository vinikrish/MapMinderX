package com.mapminder.spoken_alert;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.util.Calendar;

/**
 * Spoken date/time reminders. Each item is an exact alarm that wakes
 * {@link SpeechAlarmReceiver}, which speaks the text. Items are persisted so
 * they survive reboots and app updates ({@link SpeechBootReceiver}).
 */
final class SpeechSchedule {
    private static final String TAG = "SpokenAlertSchedule";
    private static final String PREFS = "com.mapminder.spoken_alert.schedule";
    private static final String KEY_ITEMS = "items";
    static final String EXTRA_ID = "id";

    private SpeechSchedule() {}

    /** Replaces every scheduled item with [items] (JSON objects). */
    static synchronized void replaceAll(Context context, JSONArray items) {
        cancelAlarms(context, load(context));
        save(context, items);
        for (int i = 0; i < items.length(); i++) {
            JSONObject item = items.optJSONObject(i);
            if (item != null) scheduleAlarm(context, item);
        }
    }

    /** Adds or replaces one item (used by the in-app test). */
    static synchronized void addOne(Context context, JSONObject item) {
        JSONArray items = load(context);
        JSONArray kept = new JSONArray();
        int id = item.optInt("id");
        for (int i = 0; i < items.length(); i++) {
            JSONObject o = items.optJSONObject(i);
            if (o != null && o.optInt("id") != id) kept.put(o);
        }
        kept.put(item);
        save(context, kept);
        scheduleAlarm(context, item);
    }

    /** Re-creates alarms after a reboot / update; rolls repeats forward. */
    static synchronized void restore(Context context) {
        JSONArray items = load(context);
        long now = System.currentTimeMillis();
        JSONArray kept = new JSONArray();
        for (int i = 0; i < items.length(); i++) {
            JSONObject item = items.optJSONObject(i);
            if (item == null) continue;
            long at = item.optLong("at");
            if (at <= now) {
                long next = nextOccurrence(item, now);
                if (next <= 0) continue; // one-shot in the past
                put(item, "at", next);
            }
            kept.put(item);
            scheduleAlarm(context, item);
        }
        save(context, kept);
    }

    /** The item for [id], or null. After a fire, repeats are moved forward. */
    static synchronized JSONObject takeForFire(Context context, int id) {
        JSONArray items = load(context);
        JSONArray kept = new JSONArray();
        JSONObject found = null;
        long now = System.currentTimeMillis();
        for (int i = 0; i < items.length(); i++) {
            JSONObject item = items.optJSONObject(i);
            if (item == null) continue;
            if (item.optInt("id") == id && found == null) {
                found = copy(item);
                long next = nextOccurrence(item, now);
                if (next > 0) {
                    put(item, "at", next);
                    kept.put(item);
                    scheduleAlarm(context, item);
                }
                continue;
            }
            kept.put(item);
        }
        save(context, kept);
        return found;
    }

    /** Next time after [now] for a repeating item, or 0 if it does not repeat. */
    static long nextOccurrence(JSONObject item, long now) {
        String repeat = item.optString("repeat", "");
        if (repeat.isEmpty()) return 0;
        long anchor = item.optLong("anchor", item.optLong("at"));
        Calendar base = Calendar.getInstance();
        for (int k = 1; k < 5000; k++) {
            Calendar c = (Calendar) base.clone();
            c.setTimeInMillis(anchor);
            switch (repeat) {
                case "daily": c.add(Calendar.DAY_OF_MONTH, k); break;
                case "weekly": c.add(Calendar.DAY_OF_MONTH, 7 * k); break;
                case "monthly": c.add(Calendar.MONTH, k); break;
                case "yearly": c.add(Calendar.YEAR, k); break;
                default: return 0;
            }
            if (c.getTimeInMillis() > now) return c.getTimeInMillis();
        }
        return 0;
    }

    private static void scheduleAlarm(Context context, JSONObject item) {
        AlarmManager alarms = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (alarms == null) return;
        long at = item.optLong("at");
        if (at <= System.currentTimeMillis()) return;
        PendingIntent pi = pendingIntent(context, item.optInt("id"));
        try {
            boolean exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms();
            if (exact) {
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi);
            } else {
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi);
            }
        } catch (SecurityException e) {
            Log.w(TAG, "Exact alarm not allowed, using inexact", e);
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi);
        }
    }

    private static void cancelAlarms(Context context, JSONArray items) {
        AlarmManager alarms = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (alarms == null) return;
        for (int i = 0; i < items.length(); i++) {
            JSONObject item = items.optJSONObject(i);
            if (item != null) alarms.cancel(pendingIntent(context, item.optInt("id")));
        }
    }

    private static PendingIntent pendingIntent(Context context, int id) {
        Intent intent = new Intent(context, SpeechAlarmReceiver.class);
        intent.putExtra(EXTRA_ID, id);
        return PendingIntent.getBroadcast(context, id, intent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private static JSONArray load(Context context) {
        SharedPreferences p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        try {
            return new JSONArray(p.getString(KEY_ITEMS, "[]"));
        } catch (JSONException e) {
            return new JSONArray();
        }
    }

    private static void save(Context context, JSONArray items) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .edit().putString(KEY_ITEMS, items.toString()).apply();
    }

    private static JSONObject copy(JSONObject o) {
        try { return new JSONObject(o.toString()); } catch (JSONException e) { return o; }
    }

    private static void put(JSONObject o, String key, long value) {
        try { o.put(key, value); } catch (JSONException ignored) {}
    }
}
