package com.sixamtech.hexarideuser

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val liveTripNotificationChannel = "com.sixamtech.hexarideuser/live_trip_notification"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, liveTripNotificationChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showOrUpdate" -> {
                        val data = call.arguments as? Map<*, *>
                        if (data != null) {
                            LiveTripNotificationManager.showOrUpdate(applicationContext, data)
                        }
                        result.success(null)
                    }
                    "stop" -> {
                        LiveTripNotificationManager.stop(applicationContext)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
