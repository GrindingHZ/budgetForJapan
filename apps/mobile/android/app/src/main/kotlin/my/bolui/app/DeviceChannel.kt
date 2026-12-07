package my.bolui.app

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.graphics.drawable.toBitmap
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/**
 * The device channel (port of Koban DeviceChannel without receipts, gallery and online config):
 * installed apps, app labels, versions, the alerts permission and settings pages.
 * [work] runs a block on the plugin executor and replies on the main thread.
 * [activity] gives the attached activity, or null.
 */
internal class DeviceChannel(
    private val app: Context,
    private val work: (MethodChannel.Result, String, () -> Any?) -> Unit,
    private val activity: () -> Activity?,
) {
    private var pendingAlerts: MethodChannel.Result? = null

    fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "installedApps" -> work(result, "NATIVE_ERROR") { loadApps() }
            "appLabels" -> work(result, "NATIVE_ERROR") { labels(call.argument<List<String>>("packages")!!) }
            "sdkInt" -> result.success(Build.VERSION.SDK_INT)
            "manufacturer" -> result.success(Build.MANUFACTURER.orEmpty().lowercase())
            "deviceInfo" -> work(result, "NATIVE_ERROR") { deviceInfo() }
            "versionName" -> work(result, "NATIVE_ERROR") { app.packageManager.getPackageInfo(app.packageName, 0).versionName }
            "versionCode" -> work(result, "NATIVE_ERROR") {
                val info = app.packageManager.getPackageInfo(app.packageName, 0)
                if (Build.VERSION.SDK_INT >= 28) info.longVersionCode.toInt() else @Suppress("DEPRECATION") info.versionCode
            }
            "notificationsAllowed" -> result.success(notificationsAllowed())
            "requestNotificationPermission" -> {
                val host = activity()
                if (notificationsAllowed() || host == null || pendingAlerts != null) {
                    result.success(notificationsAllowed())
                } else {
                    pendingAlerts = result
                    host.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), ALERTS_CODE)
                }
            }
            "openAppNotificationSettings" -> {
                open(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, app.packageName),
                )
                result.success(null)
            }
            "openAppInfo" -> {
                // A fresh Settings task, so the page that opens is App info and not the one left open before.
                open(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", app.packageName, null))
                        .addFlags(Intent.FLAG_ACTIVITY_CLEAR_TASK),
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /** Takes the answer of a permission dialog. Returns true when the request code is ours. */
    fun onPermissionResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != ALERTS_CODE) return false
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        val result = pendingAlerts
        pendingAlerts = null
        result?.success(granted)
        return true
    }

    /** Answers an open permission call once with the current state. The activity or the engine is gone. */
    fun cancelPending() {
        val alerts = pendingAlerts
        pendingAlerts = null
        alerts?.success(runCatching { notificationsAllowed() }.getOrDefault(false))
    }

    /** The phone and how this app got onto it, for set-up steps that differ by brand and install source. */
    private fun deviceInfo(): Map<String, Any?> = mapOf(
        "brand" to Build.BRAND.orEmpty(),
        "manufacturer" to Build.MANUFACTURER.orEmpty(),
        "model" to Build.MODEL.orEmpty(),
        "release" to Build.VERSION.RELEASE.orEmpty(),
        "sdkInt" to Build.VERSION.SDK_INT,
        "sideloaded" to sideloaded(),
    )

    /**
     * True when the app was installed from an APK file by hand. From Android 13 that locks
     * notification access behind "Allow restricted settings". A store install or `adb install` does not.
     */
    private fun sideloaded(): Boolean {
        if (Build.VERSION.SDK_INT < 30) return false
        return runCatching {
            val source = app.packageManager.getInstallSourceInfo(app.packageName)
            val installer = source.installingPackageName
            when {
                source.initiatingPackageName == SHELL -> false
                Build.VERSION.SDK_INT >= 33 && source.packageSource in FILE_SOURCES -> true
                else -> installer != null && installer != app.packageName && installer !in STORES
            }
        }.getOrDefault(false)
    }

    private fun notificationsAllowed() = Build.VERSION.SDK_INT < 33 ||
        app.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    private fun open(intent: Intent) {
        try {
            app.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: ActivityNotFoundException) {
            // No such settings page on this phone.
        }
    }

    private fun labels(packages: List<String>): Map<String, String> {
        val pm = app.packageManager
        return packages.associateWith { pkg ->
            runCatching { pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString() }.getOrDefault(pkg)
        }
    }

    /** Launcher apps other than BoLui, plus the known payment apps from the manifest queries. Not sorted. */
    private fun loadApps(): List<Map<String, Any?>> {
        val pm = app.packageManager
        val iconPx = (40 * app.resources.displayMetrics.density).toInt()
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val launcher = pm.queryIntentActivities(intent, 0).map { it.activityInfo.packageName }
        val known = KNOWN_PAYMENT_APPS.filter { pkg -> runCatching { pm.getApplicationInfo(pkg, 0) }.isSuccess }
        return (launcher + known)
            .filter { it != app.packageName }
            .distinct()
            .mapNotNull { pkg ->
                runCatching {
                    val info = pm.getApplicationInfo(pkg, 0)
                    val icon = runCatching {
                        val bitmap = pm.getApplicationIcon(info).toBitmap(iconPx, iconPx)
                        ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
                    }.getOrNull()
                    mapOf("packageName" to pkg, "label" to pm.getApplicationLabel(info).toString(), "icon" to icon)
                }.getOrNull()
            }
    }

    companion object {
        const val ALERTS_CODE = 4201
        private const val SHELL = "com.android.shell"
        private val FILE_SOURCES = setOf(
            PackageInstaller.PACKAGE_SOURCE_LOCAL_FILE,
            PackageInstaller.PACKAGE_SOURCE_DOWNLOADED_FILE,
        )
        private val STORES = setOf(
            "com.android.vending",
            "com.sec.android.app.samsungapps",
            "com.xiaomi.mipicks",
            "com.xiaomi.market",
            "com.huawei.appmarket",
            "com.heytap.market",
            "com.oppo.market",
            "com.vivo.appstore",
            "com.amazon.venezia",
        )

        /** The <queries> packages of the manifest (TR-CAP-04). */
        val KNOWN_PAYMENT_APPS = listOf(
            "com.maybank2u.life",
            "my.com.tngdigital.ewallet",
            "com.grabtaxi.passenger",
            "com.google.android.apps.walletnfcrel",
        )
    }
}
