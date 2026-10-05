package com.dhruva.focusguard

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.provider.Settings

/**
 * Wraps Android's device-wide interruption filter (Do Not Disturb) —
 * spec §23's "notification sound / interruption" dimension.
 *
 * Deliberately scoped to this one, coarser mechanism rather than
 * `NotificationListenerService` (per-notification read/dismiss access
 * across every app on the device). That's the heavier, more
 * privacy-invasive capability §23's "eventual product goal" diagram
 * describes (Gmail visible-but-silent, other apps hidden, etc.) — reading
 * every other app's notification content is a large, Play-Store-scrutinized
 * privacy surface that Phase 10's own instruction ("investigate and
 * implement platform-appropriate notification behavior") doesn't demand,
 * and building it without a demonstrated need would be exactly the kind of
 * premature infrastructure spec §35 warns against. DND Priority mode is
 * the honest, right-sized subset: it's device-wide, not
 * visible-vs-silent-per-app, but it genuinely reduces interruptions and
 * — importantly — Android's own Priority mode allows calls through by
 * default, so spec §2's "never block calls" requirement is satisfied by
 * the platform itself rather than custom per-app logic.
 *
 * "Enabling" access is not something this class can do programmatically —
 * Android requires the user to grant it through the system Settings UI
 * (`ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS`), the same "special app
 * access" pattern as accessibility/usage-access permissions, not a normal
 * runtime permission dialog.
 */
class NotificationPolicyController(private val context: Context) {
    private var previousFilter: Int? = null

    fun hasAccess(): Boolean {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.isNotificationPolicyAccessGranted
    }

    fun openSettings() {
        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        context.startActivity(intent)
    }

    /** Returns false (a no-op) if access hasn't been granted. */
    fun enable(): Boolean {
        if (!hasAccess()) return false
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        previousFilter = manager.currentInterruptionFilter
        manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
        return true
    }

    /** Restores whatever filter was active before [enable]. False (a no-op) if access isn't granted. */
    fun disable(): Boolean {
        if (!hasAccess()) return false
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.setInterruptionFilter(previousFilter ?: NotificationManager.INTERRUPTION_FILTER_ALL)
        previousFilter = null
        return true
    }
}
