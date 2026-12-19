package com.mapminder.spoken_alert;

import android.app.UiModeManager;
import android.content.Context;
import android.content.res.Configuration;
import android.media.AudioAttributes;
import android.media.AudioDeviceInfo;
import android.media.AudioFocusRequest;
import android.media.AudioManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;

import java.util.Locale;
import java.util.UUID;

/**
 * Speaks text like a navigation prompt: navigation-guidance audio attributes
 * (Android Auto and car stereos play these through the car speakers) and a
 * transient "may duck" audio focus request (music is lowered meanwhile).
 */
final class Speaker {
    interface Callback {
        /**
         * Called once on the main thread. errorCode == null means success.
         * route: "android_auto", "bluetooth_call", "bluetooth" or "speaker".
         */
        void done(boolean focusGranted, String route, String errorCode, String errorMessage);
    }

    private static final long SPEECH_TIMEOUT_MS = 30_000;

    private Speaker() {}

    static boolean isCarAudioConnected(Context context) {
        UiModeManager ui = (UiModeManager) context.getSystemService(Context.UI_MODE_SERVICE);
        // Android Auto puts the phone in car mode while it is connected.
        if (ui != null && ui.getCurrentModeType() == Configuration.UI_MODE_TYPE_CAR) return true;
        if (isAndroidAutoProjecting(context)) return true;
        AudioManager audio = (AudioManager) context.getSystemService(Context.AUDIO_SERVICE);
        if (audio == null) return false;
        for (AudioDeviceInfo d : audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS)) {
            int t = d.getType();
            if (t == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
                    || t == AudioDeviceInfo.TYPE_BLUETOOTH_SCO
                    || t == AudioDeviceInfo.TYPE_USB_DEVICE
                    || t == AudioDeviceInfo.TYPE_USB_ACCESSORY
                    || t == AudioDeviceInfo.TYPE_USB_HEADSET
                    || t == AudioDeviceInfo.TYPE_BUS) {
                return true;
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
                    && (t == AudioDeviceInfo.TYPE_BLE_HEADSET || t == AudioDeviceInfo.TYPE_BLE_SPEAKER)) {
                return true;
            }
        }
        return false;
    }

    /**
     * Whether Android Auto is projecting to a car right now, read from the
     * Android Auto app's connection provider (the one androidx.car.app's
     * CarConnection uses). UiModeManager's car mode is NOT set by current
     * Android Auto versions (Pixel 8a, Android Auto 18.1, Dec 18 drive), so
     * this is the reliable check. Used only for the activity log and the car
     * audio test for now; it does not change where speech goes.
     */
    static boolean isAndroidAutoProjecting(Context context) {
        android.database.Cursor c = null;
        try {
            c = context.getContentResolver().query(
                    android.net.Uri.parse("content://androidx.car.app.connection"),
                    new String[] {"CarConnectionState"}, null, null, null);
            if (c != null && c.moveToFirst()) {
                // 0 = not connected, 1 = Android Automotive, 2 = projection.
                return c.getInt(0) == 2;
            }
        } catch (RuntimeException ignored) {
            // Android Auto not installed or provider not visible.
        } finally {
            if (c != null) c.close();
        }
        return false;
    }

    /** Output devices right now, for diagnostics ("A2DP, SCO, BUS"). */
    static String describeOutputs(AudioManager audio) {
        if (audio == null) return "";
        StringBuilder b = new StringBuilder();
        for (AudioDeviceInfo d : audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS)) {
            String name;
            switch (d.getType()) {
                case AudioDeviceInfo.TYPE_BUILTIN_SPEAKER: name = "speaker"; break;
                case AudioDeviceInfo.TYPE_BUILTIN_EARPIECE: name = "earpiece"; break;
                case AudioDeviceInfo.TYPE_BLUETOOTH_A2DP: name = "BT media"; break;
                case AudioDeviceInfo.TYPE_BLUETOOTH_SCO: name = "BT call"; break;
                case AudioDeviceInfo.TYPE_BUS: name = "bus"; break;
                case AudioDeviceInfo.TYPE_REMOTE_SUBMIX: name = "remote submix"; break;
                case AudioDeviceInfo.TYPE_USB_DEVICE:
                case AudioDeviceInfo.TYPE_USB_ACCESSORY:
                case AudioDeviceInfo.TYPE_USB_HEADSET: name = "USB"; break;
                case AudioDeviceInfo.TYPE_TELEPHONY: continue;
                default: name = "type " + d.getType();
            }
            if (b.indexOf(name) >= 0) continue;
            if (b.length() > 0) b.append(", ");
            b.append(name);
        }
        return b.toString();
    }

    /** Where normal (non-call) speech goes right now, for the activity log. */
    static String describeRoute(Context context, AudioManager audio) {
        UiModeManager ui = (UiModeManager) context.getSystemService(Context.UI_MODE_SERVICE);
        if (ui != null && ui.getCurrentModeType() == Configuration.UI_MODE_TYPE_CAR) {
            return "android_auto";
        }
        if (audio != null) {
            for (AudioDeviceInfo d : audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS)) {
                int t = d.getType();
                if (t == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
                        || (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
                            && (t == AudioDeviceInfo.TYPE_BLE_HEADSET
                                || t == AudioDeviceInfo.TYPE_BLE_SPEAKER))) {
                    return "bluetooth";
                }
            }
        }
        return "speaker";
    }

    /** How long a car needs to open its Bluetooth call channel (SCO). */
    private static final long CALL_ROUTE_SETTLE_MS = 1500;

    static void speak(Context appContext, String text, Callback callback) {
        speak(appContext, text, false, callback);
    }

    /**
     * The Bluetooth device to use for "play as a phone call", or null to use
     * the normal route. Never used with Android Auto (car mode): Android Auto
     * already plays navigation voice in the car.
     */
    static AudioDeviceInfo callRouteDevice(Context context, AudioManager audio) {
        if (audio == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null;
        UiModeManager ui = (UiModeManager) context.getSystemService(Context.UI_MODE_SERVICE);
        if (ui != null && ui.getCurrentModeType() == Configuration.UI_MODE_TYPE_CAR) return null;
        for (AudioDeviceInfo d : audio.getAvailableCommunicationDevices()) {
            if (d.getType() == AudioDeviceInfo.TYPE_BLUETOOTH_SCO) return d;
        }
        return null;
    }

    /**
     * Reminder speech. Order: Android Auto first, then (with [asCall]) the
     * car's Bluetooth as a phone call, then the normal route.
     *
     * Android Auto plays "assistant" audio from Map Minder in the car, but
     * not navigation-guidance or media audio (car audio test, Pixel 8a,
     * Android Auto 18.1, Dec 18: test 2 "assistant" and test 4 "phone call"
     * were heard; 1 "navigation" and 3 "media" were not).
     *
     * @param asCall when true and a Bluetooth hands-free device (car) is
     *     connected without Android Auto, speak over the Bluetooth call
     *     channel, like Google Maps' "play voice as phone call".
     */
    static void speak(Context appContext, String text, boolean asCall, Callback callback) {
        if (isAndroidAutoProjecting(appContext)) {
            speak(appContext, text, false, AudioAttributes.USAGE_ASSISTANT, "android_auto",
                    callback);
            return;
        }
        speak(appContext, text, asCall, AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE,
                callback);
    }

    static void speak(Context appContext, String text, boolean asCall, int normalUsage,
            Callback callback) {
        speak(appContext, text, asCall, normalUsage, null, callback);
    }

    /**
     * @param normalUsage the audio usage when the call route is not used
     *     (reminders: navigation guidance; the car audio test tries others).
     */
    private static void speak(Context appContext, String text, boolean asCall, int normalUsage,
            String routeLabel, Callback callback) {
        final Handler main = new Handler(Looper.getMainLooper());
        final AudioManager audio = (AudioManager) appContext.getSystemService(Context.AUDIO_SERVICE);
        final AudioDeviceInfo callDevice = asCall ? callRouteDevice(appContext, audio) : null;
        final boolean useCall = callDevice != null;
        final String route = useCall ? "bluetooth_call"
                : routeLabel != null ? routeLabel : describeRoute(appContext, audio);
        final AudioAttributes attributes = new AudioAttributes.Builder()
                .setUsage(useCall ? AudioAttributes.USAGE_VOICE_COMMUNICATION : normalUsage)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build();
        final AudioFocusRequest[] focusRequest = new AudioFocusRequest[1];
        final boolean[] focusGranted = new boolean[1];
        final boolean[] finished = new boolean[1];
        final TextToSpeech[] ttsHolder = new TextToSpeech[1];
        final Runnable[] timeoutHolder = new Runnable[1];

        final java.util.function.BiConsumer<String, String> finish = (code, message) -> main.post(() -> {
            if (finished[0]) return;
            finished[0] = true;
            if (timeoutHolder[0] != null) main.removeCallbacks(timeoutHolder[0]);
            if (audio != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && focusRequest[0] != null) {
                    audio.abandonAudioFocusRequest(focusRequest[0]);
                } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                    audio.abandonAudioFocus(null);
                }
            }
            if (ttsHolder[0] != null) {
                ttsHolder[0].shutdown();
                ttsHolder[0] = null;
            }
            if (useCall && audio != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                audio.clearCommunicationDevice();
                audio.setMode(AudioManager.MODE_NORMAL);
            }
            callback.done(focusGranted[0], route, code, message);
        });
        timeoutHolder[0] = () -> finish.accept("timeout", "Speech did not finish in time.");

        main.post(() -> {
            ttsHolder[0] = new TextToSpeech(appContext, status -> {
                TextToSpeech tts = ttsHolder[0];
                if (status != TextToSpeech.SUCCESS || tts == null) {
                    finish.accept("tts_unavailable", "Text-to-speech engine is not available.");
                    return;
                }
                int lang = tts.setLanguage(Locale.getDefault());
                if (lang == TextToSpeech.LANG_MISSING_DATA || lang == TextToSpeech.LANG_NOT_SUPPORTED) {
                    tts.setLanguage(Locale.US);
                }
                tts.setAudioAttributes(attributes);
                tts.setOnUtteranceProgressListener(new UtteranceProgressListener() {
                    @Override public void onStart(String id) {}
                    @Override public void onDone(String id) { finish.accept(null, null); }
                    @Override public void onError(String id) {
                        finish.accept("tts_error", "Text-to-speech failed.");
                    }
                });
                if (audio != null) {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        focusRequest[0] = new AudioFocusRequest.Builder(
                                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                                .setAudioAttributes(attributes)
                                .build();
                        focusGranted[0] = audio.requestAudioFocus(focusRequest[0])
                                == AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
                    } else {
                        focusGranted[0] = audio.requestAudioFocus(null, AudioManager.STREAM_MUSIC,
                                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
                                == AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
                    }
                }
                main.postDelayed(timeoutHolder[0], SPEECH_TIMEOUT_MS);
                final Runnable start = () -> {
                    if (finished[0] || ttsHolder[0] == null) return;
                    int queued = ttsHolder[0].speak(text, TextToSpeech.QUEUE_FLUSH, new Bundle(),
                            UUID.randomUUID().toString());
                    if (queued != TextToSpeech.SUCCESS) {
                        finish.accept("tts_error", "Text-to-speech refused the text.");
                    }
                };
                if (useCall && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    // Open the car's call channel, give it time, then speak.
                    audio.setMode(AudioManager.MODE_IN_COMMUNICATION);
                    boolean routed = audio.setCommunicationDevice(callDevice);
                    main.postDelayed(start, routed ? CALL_ROUTE_SETTLE_MS : 0);
                } else {
                    start.run();
                }
            });
        });
    }
}
