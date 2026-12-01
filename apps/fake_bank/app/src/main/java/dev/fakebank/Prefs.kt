package dev.fakebank

import android.content.Context

/** Worker URL storage (TR-NET-05: 10.0.2.2:7070 on the emulator, localhost:7070 with adb reverse). */
object Prefs {
    private const val FILE = "fake_bank"
    private const val KEY_URL = "worker_url"

    fun workerUrl(context: Context): String =
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
            .getString(KEY_URL, null)
            ?.takeIf { it.isNotBlank() }
            ?: BuildConfig.DEFAULT_WORKER_URL

    fun setWorkerUrl(context: Context, url: String) {
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_URL, url.trim().trimEnd('/'))
            .apply()
    }
}
