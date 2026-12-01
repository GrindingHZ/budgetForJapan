package my.bolui.app.update

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import java.io.File

/** Gives an APK to the Android package installer (TR-UPD-01). Port of Koban UpdateInstaller. */
object UpdateInstaller {
    /**
     * The handler of the channel that called [install] last. [UpdateInstallReceiver] calls it
     * with the installer status, on the main thread.
     */
    @Volatile var onStatus: ((Int, String?) -> Unit)? = null

    /** The package name and version code of the APK at [file], or nulls when it is not an APK. */
    fun archiveInfo(context: Context, file: File): Pair<String?, Long?> {
        val info = context.packageManager.getPackageArchiveInfo(file.path, 0)
        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info?.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info?.versionCode?.toLong()
        }
        return info?.packageName to code
    }

    /** True only when [file] is the APK of [expectedPackage] (this app) with exactly [versionCode]. */
    fun isExpectedApk(context: Context, file: File, expectedPackage: String, versionCode: Int): Boolean {
        val (pkg, code) = archiveInfo(context, file)
        return ApkCheck.matches(pkg, code, expectedPackage, versionCode, installedPackage = context.packageName)
    }

    /** Writes [file] into a new session and commits it. Abandons the session on any error, then throws it again. */
    fun install(context: Context, file: File) {
        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        }
        val sessionId = installer.createSession(params)
        try {
            installer.openSession(sessionId).use { session ->
                session.openWrite("bolui.apk", 0, file.length()).use { out ->
                    file.inputStream().use { it.copyTo(out) }
                    session.fsync(out)
                }
                // The installer adds the status extras, so the intent must be mutable on API 31 and newer.
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
                val pending = PendingIntent.getBroadcast(
                    context,
                    sessionId,
                    Intent(context, UpdateInstallReceiver::class.java),
                    flags,
                )
                session.commit(pending.intentSender)
            }
        } catch (e: Exception) {
            // Abandon by id: this also covers a failed openSession.
            installer.abandonSession(sessionId)
            throw e
        }
    }
}
