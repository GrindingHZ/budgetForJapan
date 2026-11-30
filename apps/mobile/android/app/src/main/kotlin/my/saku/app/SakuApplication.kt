package my.saku.app

import android.app.Application
import my.saku.app.listener.NotificationAccessHelper

/** Starts the keep-alive service, the watchdog and a rebind burst at every process start (TR-CAP-03). */
class SakuApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        NotificationAccessHelper.ensureListenerActive(this)
    }
}
