package com.example.untitled5

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val callStateChannelName = "focusguard/call_state"
    private val foregroundServiceChannelName = "focusguard/foreground_service"
    private val notificationPolicyChannelName = "focusguard/notification_policy"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, callStateChannelName)
            .setStreamHandler(CallStateStreamHandler(applicationContext))

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, foregroundServiceChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        FocusMonitoringService.start(applicationContext)
                        result.success(null)
                    }
                    "stop" -> {
                        FocusMonitoringService.stop(applicationContext)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        val notificationPolicyController = NotificationPolicyController(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, notificationPolicyChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasAccess" -> result.success(notificationPolicyController.hasAccess())
                    "openSettings" -> {
                        notificationPolicyController.openSettings()
                        result.success(null)
                    }
                    "enable" -> result.success(notificationPolicyController.enable())
                    "disable" -> result.success(notificationPolicyController.disable())
                    else -> result.notImplemented()
                }
            }
    }
}
