package com.vaultly.vaultly

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.os.Handler
import android.os.Looper
import android.provider.Telephony
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Minimal, privacy-preserving bridge to the Android SMS inbox.
 *
 * Only three transient fields cross the channel: sender, body and timestamp.
 * Dart never persists the message body — it stores a hash plus extracted
 * fields. No SMS sending permission is requested anywhere in this app.
 */
class SmsBridge(
    private val activity: Activity,
    private val flutterEngine: FlutterEngine,
) {
    companion object {
        const val METHOD_CHANNEL = "com.vaultly/sms"
        const val EVENT_CHANNEL = "com.vaultly/sms_events"
        private const val REQUEST_CODE_SMS = 4701
        private const val MAX_MESSAGES = 250
    }

    private val eventSinks = mutableListOf<EventChannel.EventSink>()
    private var observer: ContentObserver? = null
    private var lastSeenTimestamp = 0L
    private var permissionResult: MethodChannel.Result? = null

    fun configure() {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result -> onMethodCall(call, result) }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    eventSinks.add(events)
                    lastSeenTimestamp = System.currentTimeMillis()
                    startObserver()
                }

                override fun onCancel(arguments: Any?) {
                    eventSinks.clear()
                    stopObserver()
                }
            })
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != REQUEST_CODE_SMS) return
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        permissionResult?.success(granted)
        permissionResult = null
    }

    private fun hasPermission(): Boolean =
        ContextCompat.checkSelfPermission(activity, Manifest.permission.READ_SMS) ==
            PackageManager.PERMISSION_GRANTED

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasPermission" -> result.success(hasPermission())

            "requestPermission" -> {
                if (hasPermission()) {
                    result.success(true)
                    return
                }
                // The Dart side must show an explanation before calling this.
                permissionResult = result
                ActivityCompat.requestPermissions(
                    activity,
                    arrayOf(Manifest.permission.READ_SMS),
                    REQUEST_CODE_SMS,
                )
            }

            "readRecent" -> {
                if (!hasPermission()) {
                    result.error(
                        "PERMISSION_DENIED",
                        "SMS read permission is not granted.",
                        null,
                    )
                    return
                }
                val limit = (call.argument<Int>("limit") ?: 100).coerceIn(1, MAX_MESSAGES)
                val since = call.argument<Long>("since") ?: 0L
                result.success(readMessages(limit, since))
            }

            "startObserving" -> {
                if (!hasPermission()) {
                    result.success(false)
                    return
                }
                lastSeenTimestamp = System.currentTimeMillis()
                startObserver()
                result.success(true)
            }

            "stopObserving" -> {
                stopObserver()
                result.success(true)
            }

            else -> result.notImplemented()
        }
    }

    private fun startObserver() {
        if (observer != null || !hasPermission()) return
        observer = object : ContentObserver(Handler(Looper.getMainLooper())) {
            override fun onChange(selfChange: Boolean) {
                emitNewMessages()
            }
        }
        activity.contentResolver.registerContentObserver(
            Telephony.Sms.CONTENT_URI,
            true,
            observer!!,
        )
    }

    private fun stopObserver() {
        observer?.let { activity.contentResolver.unregisterContentObserver(it) }
        observer = null
    }

    private fun emitNewMessages() {
        val fresh = readMessages(10, lastSeenTimestamp)
        for (message in fresh) {
            val time = message["timestamp"] as? Long ?: continue
            if (time > lastSeenTimestamp) lastSeenTimestamp = time
            eventSinks.toList().forEach { sink -> sink.success(message) }
        }
    }

    private fun readMessages(limit: Int, since: Long): List<Map<String, Any?>> {
        val output = mutableListOf<Map<String, Any?>>()
        val projection = arrayOf(
            Telephony.Sms.ADDRESS,
            Telephony.Sms.BODY,
            Telephony.Sms.DATE,
        )
        val cursor: android.database.Cursor? = activity.contentResolver.query(
            Telephony.Sms.CONTENT_URI,
            projection,
            "${Telephony.Sms.DATE} > ?",
            arrayOf(since.toString()),
            "${Telephony.Sms.DATE} DESC",
        )
        cursor?.use { c ->
            val senderIndex = c.getColumnIndex(Telephony.Sms.ADDRESS)
            val bodyIndex = c.getColumnIndex(Telephony.Sms.BODY)
            val dateIndex = c.getColumnIndex(Telephony.Sms.DATE)
            while (c.moveToNext() && output.size < limit) {
                output.add(
                    mapOf(
                        "sender" to if (senderIndex >= 0) c.getString(senderIndex) else "",
                        "body" to if (bodyIndex >= 0) c.getString(bodyIndex) else "",
                        "timestamp" to if (dateIndex >= 0) c.getLong(dateIndex) else 0L,
                    ),
                )
            }
        }
        return output
    }
}
