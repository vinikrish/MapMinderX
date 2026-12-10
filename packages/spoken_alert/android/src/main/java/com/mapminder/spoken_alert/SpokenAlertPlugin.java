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
                Speaker.speak(context, text, (focus, code, message) -> main.post(() -> {
                    if (replied[0]) return;
                    replied[0] = true;
                    if (code == null) result.success(focus);
                    else result.error(code, message, null);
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
