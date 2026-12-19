package com.mapminder.app

import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.location.LocationManager
import android.os.Build
import android.util.Log
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.chunkytofustudios.native_geofence.Constants
import com.chunkytofustudios.native_geofence.receivers.NativeGeofenceBroadcastReceiver
import com.chunkytofustudios.native_geofence.util.GeofenceEvents
import com.chunkytofustudios.native_geofence.util.GeofenceWires
import com.chunkytofustudios.native_geofence.util.NativeGeofencePersistence
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices
import com.google.android.gms.tasks.Tasks
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.TimeUnit

/**
 * Background check: gives Google Play services the saved places again, about
 * every 6 hours, without the app being opened.
 *
 * Google Play services can silently drop an app's geofences (for example
 * when Play services itself is updated, or when location was switched off).
 * Before this job, Map Minder only re-registered them when the app was
 * opened, so after such an event no reminder fired until the user opened
 * the app (Pixel, Dec 18: Play services updated Dec 17 04:40, no reminders
 * on the next drive until the app was opened).
 *
 * The places come from native_geofence's own saved list (the same list its
 * reboot receiver uses), so no Flutter code has to run. Adding a geofence
 * with an existing id replaces it; there is no initial trigger, so this never
 * shows a reminder by itself.
 *
 * Results are written to the "mapminder_background" preferences; the app
 * copies notable ones into its activity log (SpokenAlert.takeBackgroundNotes).
 */
class GeofenceRefreshWorker(context: Context, params: WorkerParameters) :
    Worker(context, params) {

    companion object {
        private const val TAG = "MapMinderBgCheck"
        private const val WORK_NAME = "mapminder.geofenceRefresh"
        const val PREFS = "mapminder_background"
        private const val KEY_LAST_CHECK = "lastCheckMs"
        private const val KEY_LAST_RESULT = "lastResult"
        private const val KEY_LAST_COUNT = "lastCount"
        private const val KEY_GMS_UPDATED = "gmsLastUpdateTime"
        private const val KEY_NOTES = "notes"
        private const val KEY_LAST_FAILED = "lastFailed"
        private const val MAX_NOTES = 20
        private const val MAX_PER_REQUEST = 100

        /** Schedules the periodic check (keeps an existing schedule). */
        @JvmStatic
        fun schedule(context: Context) {
            try {
                val request = PeriodicWorkRequestBuilder<GeofenceRefreshWorker>(
                    6, TimeUnit.HOURS, 1, TimeUnit.HOURS
                ).build()
                WorkManager.getInstance(context.applicationContext)
                    .enqueueUniquePeriodicWork(
                        WORK_NAME, ExistingPeriodicWorkPolicy.KEEP, request
                    )
            } catch (e: Exception) {
                Log.e(TAG, "Could not schedule the background check: $e")
            }
        }

        /**
         * Runs one check about a minute from now (after a reboot or an app
         * update), in addition to the periodic schedule.
         */
        @JvmStatic
        fun runSoon(context: Context) {
            try {
                val request = OneTimeWorkRequestBuilder<GeofenceRefreshWorker>()
                    .setInitialDelay(1, TimeUnit.MINUTES)
                    .build()
                WorkManager.getInstance(context.applicationContext)
                    .enqueueUniqueWork(
                        "$WORK_NAME.once", ExistingWorkPolicy.REPLACE, request
                    )
            } catch (e: Exception) {
                Log.e(TAG, "Could not schedule a background check: $e")
            }
        }

        /** Adds a line for the app's activity log. */
        fun addNote(context: Context, text: String) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val notes = try {
                JSONArray(prefs.getString(KEY_NOTES, "[]"))
            } catch (_: Exception) {
                JSONArray()
            }
            notes.put(JSONObject().put("atMs", System.currentTimeMillis()).put("text", text))
            while (notes.length() > MAX_NOTES) notes.remove(0)
            prefs.edit().putString(KEY_NOTES, notes.toString()).apply()
        }
    }

    override fun doWork(): Result {
        val context = applicationContext
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()

        // Was Google Play services updated since the last check?
        val gmsUpdated = gmsLastUpdateTime(context)
        val previousGms = prefs.getLong(KEY_GMS_UPDATED, 0L)
        val gmsChanged = previousGms != 0L && gmsUpdated != 0L && gmsUpdated != previousGms

        val geofences = try {
            NativeGeofencePersistence.getAllGeofences(context)
        } catch (e: Exception) {
            Log.e(TAG, "Could not read the saved places: $e")
            emptyList()
        }

        val result: String
        var failed = false
        if (geofences.isEmpty()) {
            result = "no_places"
        } else if (!isLocationOn(context)) {
            // Play services refuses geofences while location is off. The next
            // check (or opening the app) registers them once it is on again.
            result = "location_off"
            failed = true
        } else {
            result = reRegister(context, geofences)
            failed = result != "ok"
        }

        val wasFailing = prefs.getBoolean(KEY_LAST_FAILED, false)
        val editor = prefs.edit()
            .putLong(KEY_LAST_CHECK, now)
            .putString(KEY_LAST_RESULT, result)
            .putInt(KEY_LAST_COUNT, if (failed) 0 else geofences.size)
            .putBoolean(KEY_LAST_FAILED, failed)
        if (gmsUpdated != 0L) editor.putLong(KEY_GMS_UPDATED, gmsUpdated)
        editor.apply()

        // Only notable events go to the activity log (it keeps 500 lines).
        when {
            failed && result == "location_off" && !wasFailing ->
                addNote(context, "Background check: location is off, so places " +
                    "cannot be monitored. Turn location on.")
            failed && !wasFailing ->
                addNote(context, "Background check: could not register places " +
                    "with Google Play services ($result).")
            !failed && wasFailing ->
                addNote(context, "Background check: places registered again " +
                    "(${geofences.size}).")
            !failed && gmsChanged && geofences.isNotEmpty() ->
                addNote(context, "Background check: Google Play services was " +
                    "updated; ${geofences.size} places registered again.")
        }
        Log.i(TAG, "Background check: $result (${geofences.size} places)")
        // Never ask WorkManager to retry: the next periodic run is soon.
        return Result.success()
    }

    @SuppressLint("MissingPermission")
    private fun reRegister(
        context: Context,
        geofences: List<com.chunkytofustudios.native_geofence.generated.GeofenceWire>
    ): String {
        val client = LocationServices.getGeofencingClient(context)
        // Same groups, PendingIntent and settings as native_geofence uses
        // (NativeGeofenceApiImpl.createGeofenceHelper), so events reach the
        // same handler and later removals by the plugin still match.
        val groups = geofences.groupBy {
            Pair(it.callbackHandle, GeofenceEvents.createMask(it.androidSettings.initialTriggers))
        }
        for ((key, list) in groups) {
            for (chunk in list.chunked(MAX_PER_REQUEST)) {
                val request = GeofencingRequest.Builder().apply {
                    setInitialTrigger(key.second)
                    for (g in chunk) addGeofence(GeofenceWires.toGeofence(g))
                }.build()
                try {
                    Tasks.await(
                        client.addGeofences(request, pendingIntent(context, key.first)),
                        60, TimeUnit.SECONDS
                    )
                } catch (e: Exception) {
                    val cause = e.cause ?: e
                    val code = (cause as? ApiException)?.statusCode
                    Log.e(TAG, "Re-registering failed: $cause")
                    return if (code != null) "error $code" else "error ${cause.javaClass.simpleName}"
                }
            }
        }
        return "ok"
    }

    private fun pendingIntent(context: Context, callbackHandle: Long): PendingIntent {
        val intent = Intent(context, NativeGeofenceBroadcastReceiver::class.java)
        intent.putExtra(Constants.CALLBACK_HANDLE_KEY, callbackHandle)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }

    private fun isLocationOn(context: Context): Boolean {
        val lm = context.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
            ?: return true
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            lm.isLocationEnabled
        } else {
            lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
        }
    }

    private fun gmsLastUpdateTime(context: Context): Long = try {
        context.packageManager.getPackageInfo("com.google.android.gms", 0).lastUpdateTime
    } catch (_: Exception) {
        0L
    }
}

/**
 * After a reboot or an app update: keeps the periodic check scheduled and runs
 * one check soon.
 */
class BackgroundCheckReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        GeofenceRefreshWorker.schedule(context)
        GeofenceRefreshWorker.runSoon(context)
    }
}
