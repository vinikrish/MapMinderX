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
        /** Called once on the main thread. error == null means success. */
        void done(boolean focusGranted, String errorCode, String errorMessage);
    }

    private static final long SPEECH_TIMEOUT_MS = 30_000;

    private Speaker() {}

    static boolean isCarAudioConnected(Context context) {
        UiModeManager ui = (UiModeManager) context.getSystemService(Context.UI_MODE_SERVICE);
        // Android Auto puts the phone in car mode while it is connected.
        if (ui != null && ui.getCurrentModeType() == Configuration.UI_MODE_TYPE_CAR) return true;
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

    static void speak(Context appContext, String text, Callback callback) {
        final Handler main = new Handler(Looper.getMainLooper());
        final AudioManager audio = (AudioManager) appContext.getSystemService(Context.AUDIO_SERVICE);
        final AudioAttributes attributes = new AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)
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
            callback.done(focusGranted[0], code, message);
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
                int queued = tts.speak(text, TextToSpeech.QUEUE_FLUSH, new Bundle(),
                        UUID.randomUUID().toString());
                if (queued != TextToSpeech.SUCCESS) {
                    finish.accept("tts_error", "Text-to-speech refused the text.");
                }
            });
        });
    }
}
