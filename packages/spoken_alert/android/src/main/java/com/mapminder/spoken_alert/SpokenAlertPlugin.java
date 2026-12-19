package com.mapminder.spoken_alert;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;

import androidx.annotation.NonNull;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.List;
import java.util.Map;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Speaks reminder text (see {@link Speaker}) and schedules spoken date/time
 * reminders (see {@link SpeechSchedule}).
 */
public class SpokenAlertPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private MethodChannel channel;
    private Context context;
    private final Handler main = new Handler(Looper.getMainLooper());

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "com.mapminder/spoken_alert");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        channel = null;
    }

    /** Written by the app's GeofenceRefreshWorker (background check). */
    static final String BACKGROUND_PREFS = "mapminder_background";

    private java.util.List<Object> takeBackgroundNotes() {
        android.content.SharedPreferences prefs =
                context.getSharedPreferences(BACKGROUND_PREFS, Context.MODE_PRIVATE);
        java.util.List<Object> out = new java.util.ArrayList<>();
        try {
            JSONArray notes = new JSONArray(prefs.getString("notes", "[]"));
            for (int i = 0; i < notes.length(); i++) {
                JSONObject n = notes.getJSONObject(i);
                java.util.Map<String, Object> m = new java.util.HashMap<>();
                m.put("atMs", String.valueOf(n.optLong("atMs")));
                m.put("text", n.optString("text"));
                out.add(m);
            }
        } catch (org.json.JSONException ignored) {
        }
        prefs.edit().remove("notes").apply();
        return out;
    }

    /**
     * Car audio test: speaks four numbered sentences, each with a different
     * kind of audio, so the user can tell which ones the car plays while
     * Android Auto is connected. Returns one result per sentence.
     */
    private void runCarAudioTest(MethodChannel.Result result) {
        final String[] texts = {
            "Test 1. Navigation voice.",
            "Test 2. Assistant voice.",
            "Test 3. Media voice.",
            "Test 4. Phone call voice.",
        };
        final int[] usages = {
            android.media.AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE,
            android.media.AudioAttributes.USAGE_ASSISTANT,
            android.media.AudioAttributes.USAGE_MEDIA,
            android.media.AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE,
        };
        final String[] names = {"navigation", "assistant", "media", "phone call"};
        final java.util.List<Object> results = new java.util.ArrayList<>();
        final android.media.AudioManager audio =
                (android.media.AudioManager) context.getSystemService(Context.AUDIO_SERVICE);
        final boolean aa = Speaker.isAndroidAutoProjecting(context);
        final String outputs = Speaker.describeOutputs(audio);
        final Runnable[] next = new Runnable[1];
        final int[] index = {0};
        next[0] = () -> {
            final int i = index[0];
            if (i >= texts.length) {
                java.util.Map<String, Object> r = new java.util.HashMap<>();
                r.put("androidAuto", aa);
                r.put("outputs", outputs);
                r.put("results", results);
                result.success(r);
                return;
            }
            Speaker.speak(context, texts[i], i == 3, usages[i], (focus, route, code, message) -> {
                java.util.Map<String, Object> m = new java.util.HashMap<>();
                m.put("n", i + 1);
                m.put("kind", names[i]);
                m.put("focus", focus);
                m.put("route", route);
                m.put("error", code);
                results.add(m);
                index[0] = i + 1;
                main.postDelayed(next[0], 1500);
            });
        };
        main.post(next[0]);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "isCarAudioConnected":
                result.success(Speaker.isCarAudioConnected(context));
                break;
            case "speak": {
                String text = call.argument("text");
                if (text == null || text.trim().isEmpty()) {
                    result.error("empty_text", "Nothing to speak.", null);
                    break;
                }
                final boolean[] replied = new boolean[1];
                Boolean asCallArg = call.argument("asCall");
                boolean asCall = asCallArg != null && asCallArg;
                Speaker.speak(context, text, asCall, (focus, route, code, message) -> main.post(() -> {
                    if (replied[0]) return;
                    replied[0] = true;
                    if (code == null) {
                        java.util.Map<String, Object> r = new java.util.HashMap<>();
                        r.put("focus", focus);
                        r.put("route", route);
                        r.put("androidAuto", Speaker.isAndroidAutoProjecting(context));
                        result.success(r);
                    } else {
                        result.error(code, message + " (route: " + route + ")", null);
                    }
                }));
                break;
            }
            case "scheduleSpeech": {
                try {
                    List<Map<String, Object>> items = call.argument("items");
                    JSONArray array = new JSONArray();
                    if (items != null) {
                        for (Map<String, Object> m : items) array.put(new JSONObject(m));
                    }
                    SpeechSchedule.replaceAll(context, array);
                    result.success(array.length());
                } catch (RuntimeException e) {
                    result.error("schedule_failed", e.toString(), null);
                }
                break;
            }
            case "scheduleTestSpeech": {
                Map<String, Object> item = call.argument("item");
                if (item == null) { result.error("bad_args", "item missing", null); break; }
                SpeechSchedule.addOne(context, new JSONObject(item));
                result.success(null);
                break;
            }
            case "shareText": {
                String subject = call.argument("subject");
                String body = call.argument("text");
                android.content.Intent send = new android.content.Intent(android.content.Intent.ACTION_SEND);
                send.setType("text/plain");
                send.putExtra(android.content.Intent.EXTRA_SUBJECT, subject);
                send.putExtra(android.content.Intent.EXTRA_TEXT, body);
                android.content.Intent chooser = android.content.Intent.createChooser(send, subject);
                chooser.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK);
                try {
                    context.startActivity(chooser);
                    result.success(true);
                } catch (RuntimeException e) {
                    result.error("share_failed", e.toString(), null);
                }
                break;
            }
            case "carAudioTest":
                runCarAudioTest(result);
                break;
            case "takeBackgroundNotes":
                result.success(takeBackgroundNotes());
                break;
            case "backgroundStatus": {
                android.content.SharedPreferences prefs =
                        context.getSharedPreferences(BACKGROUND_PREFS, Context.MODE_PRIVATE);
                java.util.Map<String, Object> r = new java.util.HashMap<>();
                long last = prefs.getLong("lastCheckMs", 0L);
                if (last > 0) r.put("lastCheckMs", last);
                r.put("lastResult", prefs.getString("lastResult", null));
                r.put("lastCount", prefs.getInt("lastCount", 0));
                android.os.PowerManager pm =
                        (android.os.PowerManager) context.getSystemService(Context.POWER_SERVICE);
                r.put("batteryUnrestricted",
                        pm != null && pm.isIgnoringBatteryOptimizations(context.getPackageName()));
                result.success(r);
                break;
            }
            case "openAppBatterySettings": {
                android.content.Intent i = new android.content.Intent(
                        android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        android.net.Uri.fromParts("package", context.getPackageName(), null));
                i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK);
                try {
                    context.startActivity(i);
                    result.success(true);
                } catch (RuntimeException e) {
                    result.success(false);
                }
                break;
            }
            case "setPrecisePlaces":
            case "startPreciseTracking":
                // iOS only.
                result.success(null);
                break;
            case "takePreciseFires":
                result.success(new java.util.ArrayList<Object>());
                break;
            case "soundDurationMs":
            case "voiceInfo":
                result.success(null);
                break;
            case "existingSpeechSound":
            case "deleteSpeechSounds":
                result.success(null);
                break;
            case "prepareSpeechSound":
                // iOS only; Android speaks at the reminder time instead.
                result.success(null);
                break;
            default:
                result.notImplemented();
        }
    }
}
