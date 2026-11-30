package my.bolui.app

import android.app.Application
import android.content.Intent
import android.content.pm.PackageInstaller
import android.provider.Settings
import androidx.test.core.app.ApplicationProvider
import io.flutter.plugin.common.FlutterException
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.util.concurrent.Executor
import my.bolui.app.update.UpdateInstaller
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/** The my.bolui.app/update channel (TR-UPD-01, TC-UPD-01). Port of Koban UpdateChannelTest. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class UpdateChannelTest {
    private val update = "my.bolui.app/update"
    private lateinit var context: Application
    private lateinit var messenger: FakeMessenger

    private fun nextSessionId(): Int = context.packageManager.packageInstaller.let {
        val id = it.createSession(PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL))
        it.abandonSession(id)
        id
    }

    /** Sends a call that must fail and returns its error. */
    private fun callForError(method: String, args: Any?): FlutterException {
        val reply = messenger.send(update, method, args)
        assertNotNull("no reply to $method", reply)
        try {
            StandardMethodCodec.INSTANCE.decodeEnvelope(reply!!.also { it.rewind() })
        } catch (e: FlutterException) {
            return e
        }
        fail("$method did not fail")
        throw IllegalStateException()
    }

    @Before fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        messenger = FakeMessenger()
        BoLuiNativePlugin(Executor { it.run() }).register(context, messenger)
    }

    @After fun tearDown() {
        UpdateInstaller.onStatus = null
    }

    @Test fun tcUpd01AFileThatIsNotTheBoLuiApkIsRefusedWithoutASession() {
        val baseline = nextSessionId()
        val dir = File(context.cacheDir, "updates").also { it.mkdirs() }
        val f = File(dir, "bolui-9.apk").also { it.writeText("not an apk") }
        val error = callForError(
            "install",
            mapOf("path" to f.path, "expectedPackage" to context.packageName, "expectedVersionCode" to 9),
        )
        assertEquals("WRONG_APK", error.code)
        // Session ids count up: the next session gets the id after the baseline, so the call made none.
        assertEquals(baseline + 1, nextSessionId())
    }

    @Test fun tcUpd01AnotherExpectedPackageIsRefused() {
        val dir = File(context.cacheDir, "updates").also { it.mkdirs() }
        val f = File(dir, "bolui-9.apk").also { it.writeText("not an apk") }
        val error = callForError(
            "install",
            mapOf("path" to f.path, "expectedPackage" to "com.evil.app", "expectedVersionCode" to 9),
        )
        assertEquals("WRONG_APK", error.code)
    }

    @Test fun canInstallFollowsThePhoneSetting() {
        shadowOf(context.packageManager).setCanRequestPackageInstalls(false)
        assertEquals(false, messenger.call(update, "canInstall"))
        shadowOf(context.packageManager).setCanRequestPackageInstalls(true)
        assertEquals(true, messenger.call(update, "canInstall"))
    }

    @Test fun openInstallSettingsOpensTheUnknownAppsPage() {
        messenger.call(update, "openInstallSettings")
        val started: Intent = shadowOf(context).nextStartedActivity
        assertEquals(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, started.action)
        assertEquals("package:${context.packageName}", started.dataString)
        assertTrue(started.flags and Intent.FLAG_ACTIVITY_NEW_TASK != 0)
    }

    @Test fun versionCodeIsTheInstalledVersion() {
        val expected = context.packageManager.getPackageInfo(context.packageName, 0).longVersionCode
        assertEquals(expected, (messenger.call(update, "versionCode") as Number).toLong())
    }

    @Test @Config(sdk = [26]) fun versionCodeWorksOnTheOldestPhone() {
        @Suppress("DEPRECATION")
        val expected = context.packageManager.getPackageInfo(context.packageName, 0).versionCode.toLong()
        assertEquals(expected, (messenger.call(update, "versionCode") as Number).toLong())
    }

    @Test fun packageNameIsTheInstalledApp() {
        assertEquals(context.packageName, messenger.call(update, "packageName"))
    }
}
