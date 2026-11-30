package dev.fakebank

import android.app.Notification
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import java.util.concurrent.atomic.AtomicInteger

/**
 * TR-SIM-02: foreground service that long-polls GET {workerUrl}/v1/outbox/{packageName}?wait=25,
 * posts each item, then acks it with POST /v1/outbox/{id}/ack. An item that fails to post is not
 * acked, so sim-worker redelivers it after its lease.
 */
class PollerService : Service() {
    companion object {
        private const val TAG = "FakeBankPoller"
        private const val FGS_ID = 1
        const val WAIT_SECONDS = 25
        const val ACTION_STOP = "dev.fakebank.STOP"

        /** Bumped on every start/stop so a thread still blocked in an old poll exits quietly. */
        private val generation = AtomicInteger()

        val running: Boolean get() = activeGeneration != 0
        @Volatile private var activeGeneration: Int = 0
        @Volatile var status: String = "stopped"
            private set
        @Volatile var listener: ((String) -> Unit)? = null

        fun start(context: Context) {
            context.startForegroundService(Intent(context, PollerService::class.java))
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, PollerService::class.java))
        }

        private fun setStatus(s: String) {
            if (s != "stopped" && activeGeneration == 0) return
            status = s
            listener?.invoke(s)
        }
    }

    @Volatile private var thread: Thread? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        val poster = NotificationPoster(this)
        poster.ensureChannels()
        val fgs = foregroundNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(FGS_ID, fgs, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(FGS_ID, fgs)
        }
        if (thread?.isAlive != true) {
            val gen = generation.incrementAndGet()
            activeGeneration = gen
            thread = Thread({ loop(poster, gen) }, "fake-bank-poller").also { it.start() }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        generation.incrementAndGet()
        activeGeneration = 0
        thread?.interrupt()
        thread = null
        setStatus("stopped")
        super.onDestroy()
    }

    private fun loop(poster: NotificationPoster, gen: Int) {
        fun current() = generation.get() == gen
        var backoffMs = 1_000L
        while (current() && !Thread.currentThread().isInterrupted) {
            val url = Prefs.workerUrl(this)
            val client = WorkerClient(url)
            try {
                setStatus("polling $url (${packageName})")
                val items = client.poll(packageName, WAIT_SECONDS)
                backoffMs = 1_000L
                for (item in items) {
                    // Stopped while blocked in the poll: leave the item unacked; the worker redelivers it.
                    if (!current()) break
                    if (!poster.canPost()) {
                        setStatus("notifications are blocked for this app; not acking ${item.id}")
                        continue
                    }
                    poster.post(item)
                    client.ack(item.id)
                    setStatus("posted ${item.id.take(8)} (repeat ${item.repeat}${if (item.groupSummary) ", summary" else ""})")
                }
            } catch (e: InterruptedException) {
                break
            } catch (e: Exception) {
                if (!current()) break
                Log.w(TAG, "poll failed: ${e.message}")
                setStatus("worker unreachable at $url: ${e.javaClass.simpleName}; retry in ${backoffMs / 1000}s")
                try {
                    Thread.sleep(backoffMs)
                } catch (_: InterruptedException) {
                    break
                }
                backoffMs = (backoffMs * 2).coerceAtMost(15_000L)
            }
        }
    }

    /**
     * Static on purpose: every update would be another onNotificationPosted for BoLui's listener
     * (this package is a watched payment app). No amounts in it, so it never becomes a card.
     */
    private fun foregroundNotification(): Notification {
        val open = PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
        )
        return Notification.Builder(this, NotificationPoster.CHANNEL_POLLER)
            .setSmallIcon(R.drawable.ic_stat_bank)
            .setContentTitle(getString(R.string.app_name))
            .setContentText("Simulator poller is on")
            .setContentIntent(open)
            .setOngoing(true)
            .build()
    }
}
