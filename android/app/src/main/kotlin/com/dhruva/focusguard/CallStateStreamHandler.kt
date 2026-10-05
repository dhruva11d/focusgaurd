package com.dhruva.focusguard

import android.content.Context
import android.telephony.PhoneStateListener
import android.telephony.TelephonyManager
import io.flutter.plugin.common.EventChannel

/**
 * Streams the device's call state (idle/ringing/active) to Dart over an
 * EventChannel.
 *
 * Uses the classic PhoneStateListener API — deprecated since API 31 in
 * favor of TelephonyCallback, but still functional, and the only option
 * that works across this project's full minSdk range (21+); TelephonyCallback
 * doesn't exist before API 31. This is a deliberate simplification (one
 * code path, not two) rather than an oversight.
 *
 * Requires READ_PHONE_STATE at runtime. The Dart side is responsible for
 * requesting that permission before ever listening to this channel — this
 * class only provides a safety-net SecurityException handler in case
 * permission is revoked between the request and this call.
 */
class CallStateStreamHandler(private val context: Context) : EventChannel.StreamHandler {
    private var telephonyManager: TelephonyManager? = null
    private var listener: PhoneStateListener? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        try {
            val manager = context.getSystemService(Context.TELEPHONY_SERVICE) as TelephonyManager
            telephonyManager = manager

            @Suppress("DEPRECATION")
            val phoneStateListener = object : PhoneStateListener() {
                @Deprecated("Deprecated in Java, but still the only cross-API-level option (see class doc)")
                override fun onCallStateChanged(state: Int, phoneNumber: String?) {
                    events.success(callStateName(state))
                }
            }
            listener = phoneStateListener

            @Suppress("DEPRECATION")
            manager.listen(phoneStateListener, PhoneStateListener.LISTEN_CALL_STATE)
        } catch (e: SecurityException) {
            events.error("PERMISSION_DENIED", "READ_PHONE_STATE not granted", null)
        } catch (e: Exception) {
            events.error("UNAVAILABLE", e.message, null)
        }
    }

    override fun onCancel(arguments: Any?) {
        @Suppress("DEPRECATION")
        listener?.let { telephonyManager?.listen(it, PhoneStateListener.LISTEN_NONE) }
        listener = null
        telephonyManager = null
    }

    private fun callStateName(state: Int): String = when (state) {
        TelephonyManager.CALL_STATE_RINGING -> "ringing"
        TelephonyManager.CALL_STATE_OFFHOOK -> "active"
        else -> "none"
    }
}
