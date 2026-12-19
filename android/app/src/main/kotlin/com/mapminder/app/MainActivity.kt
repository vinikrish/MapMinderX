package com.mapminder.app

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Re-register saved places in the background every ~6 h, so
        // reminders keep working without opening the app.
        GeofenceRefreshWorker.schedule(this)
    }
}
