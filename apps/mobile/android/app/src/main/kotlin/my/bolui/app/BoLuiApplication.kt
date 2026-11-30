package my.bolui.app

import android.app.Application
import my.bolui.app.listener.NotificationAccessHelper

/** Starts the keep-alive service, the watchdog and a rebind burst at every process start (TR-CAP-03). */
class BoLuiApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        NotificationAccessHelper.ensureListenerActive(this)
    }
}
