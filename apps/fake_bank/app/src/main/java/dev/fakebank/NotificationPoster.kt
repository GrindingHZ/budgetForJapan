package dev.fakebank

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context

/**
 * Posts payment notifications the way the imitated app would (TR-SIM-02): BigTextStyle with
 * title + text. repeat > 1 re-posts the same notification (same tag and id) so the listener
 * sees it again (TC-CAP-11); groupSummary adds a group summary (TC-CAP-10).
 */
class NotificationPoster(private val context: Context) {
    private val nm = context.getSystemService(NotificationManager::class.java)

    companion object {
        const val CHANNEL_PAYMENTS = "payments"
        const val CHANNEL_POLLER = "poller"
        const val GROUP_KEY = "dev.fakebank.PAYMENTS"
        private const val REPEAT_GAP_MS = 400L

        /** Stable, positive notification id per outbox item id. */
        fun notificationId(itemId: String): Int = (itemId.hashCode() and 0x7fffffff).coerceAtLeast(1000)
    }

    fun ensureChannels() {
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_PAYMENTS, context.getString(R.string.channel_payments), NotificationManager.IMPORTANCE_DEFAULT),
        )
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL_POLLER, context.getString(R.string.channel_poller), NotificationManager.IMPORTANCE_MIN),
        )
    }

    fun canPost(): Boolean = nm.areNotificationsEnabled()

    /** Blocking (sleeps between repeats); call from a worker thread. */
    fun post(item: OutboxItem) {
        ensureChannels()
        val id = notificationId(item.id)
        val whenMs = System.currentTimeMillis()
        val times = item.repeat.coerceIn(1, 5)
        for (i in 0 until times) {
            if (i > 0) Thread.sleep(REPEAT_GAP_MS)
            nm.notify(item.id, id, build(item, whenMs))
        }
        if (item.groupSummary) {
            nm.notify("summary", 1, buildSummary(item))
        }
    }

    private fun build(item: OutboxItem, whenMs: Long): Notification {
        val b = Notification.Builder(context, CHANNEL_PAYMENTS)
            .setSmallIcon(R.drawable.ic_stat_bank)
            .setContentTitle(item.title)
            .setContentText(item.text)
            .setStyle(Notification.BigTextStyle().setBigContentTitle(item.title).bigText(item.text))
            .setWhen(whenMs)
            .setShowWhen(true)
            .setAutoCancel(true)
            .setOnlyAlertOnce(false)
            .setCategory(Notification.CATEGORY_STATUS)
        if (item.groupSummary) b.setGroup(GROUP_KEY)
        return b.build()
    }

    private fun buildSummary(item: OutboxItem): Notification =
        Notification.Builder(context, CHANNEL_PAYMENTS)
            .setSmallIcon(R.drawable.ic_stat_bank)
            .setContentTitle(item.title)
            .setContentText("New transaction notifications")
            .setStyle(Notification.InboxStyle().addLine(item.text).setSummaryText(item.title))
            .setGroup(GROUP_KEY)
            .setGroupSummary(true)
            .setAutoCancel(true)
            .build()
}
