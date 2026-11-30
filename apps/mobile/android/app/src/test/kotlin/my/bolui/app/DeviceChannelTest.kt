package my.bolui.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.ResolveInfo
import android.os.Looper
import androidx.test.core.app.ApplicationProvider
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.StandardMethodCodec
import java.lang.reflect.Proxy
import java.util.concurrent.Executor
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class DeviceChannelTest {
    private val device = "my.bolui.app/device"
    private val direct = Executor { it.run() }
    private lateinit var context: Context
    private lateinit var messenger: FakeMessenger
    private lateinit var plugin: BoLuiNativePlugin

    @Before fun setUp() {
        context = ApplicationProvider.getApplicationContext()
        messenger = FakeMessenger()
        plugin = BoLuiNativePlugin(direct)
        plugin.register(context, messenger)
    }

    /** An activity binding that only knows its activity. */
    private fun binding(): ActivityPluginBinding {
        val activity = Robolectric.buildActivity(Activity::class.java).create().get()
        return Proxy.newProxyInstance(javaClass.classLoader, arrayOf(ActivityPluginBinding::class.java)) { _, method, _ ->
            if (method.name == "getActivity") activity else null
        } as ActivityPluginBinding
    }

    /** Sends a call and keeps every reply it gets, so a test can count them. */
    private fun callAndCollect(method: String): MutableList<Any?> {
        val replies = mutableListOf<Any?>()
        val message = StandardMethodCodec.INSTANCE.encodeMethodCall(MethodCall(method, null)).also { it.rewind() }
        messenger.handlers.getValue(device).onMessage(message) {
            replies.add(StandardMethodCodec.INSTANCE.decodeEnvelope(it!!.also { b -> b.rewind() }))
        }
        shadowOf(Looper.getMainLooper()).idle()
        return replies
    }

    private fun answerDialog(code: Int, grants: IntArray): Boolean {
        val handled = plugin.onRequestPermissionsResult(code, arrayOf(), grants)
        shadowOf(Looper.getMainLooper()).idle()
        return handled
    }

    @Test fun aGrantAnswersTrueExactlyOnce() {
        plugin.onAttachedToActivity(binding())
        val replies = callAndCollect("requestNotificationPermission")
        assertEquals(0, replies.size)
        assertTrue(answerDialog(4201, intArrayOf(PackageManager.PERMISSION_GRANTED)))
        assertEquals(listOf<Any?>(true), replies)
        // A repeated result finds nothing pending and sends no second reply.
        assertTrue(answerDialog(4201, intArrayOf(PackageManager.PERMISSION_GRANTED)))
        assertEquals(1, replies.size)
    }

    @Test fun emptyGrantResultsAnswerFalse() {
        plugin.onAttachedToActivity(binding())
        val alerts = callAndCollect("requestNotificationPermission")
        assertTrue(answerDialog(4201, intArrayOf()))
        assertEquals(listOf<Any?>(false), alerts)
    }

    @Test fun aSecondRequestWhilePendingAnswersAtOnceAndTheFirstAnswersOnceLater() {
        plugin.onAttachedToActivity(binding())
        val first = callAndCollect("requestNotificationPermission")
        val second = callAndCollect("requestNotificationPermission")
        assertEquals(0, first.size)
        assertEquals(listOf<Any?>(false), second)
        answerDialog(4201, intArrayOf(PackageManager.PERMISSION_GRANTED))
        assertEquals(listOf<Any?>(true), first)
        assertEquals(1, second.size)
    }

    @Test fun anUnknownRequestCodeIsNotHandled() {
        plugin.onAttachedToActivity(binding())
        val replies = callAndCollect("requestNotificationPermission")
        assertFalse(answerDialog(9999, intArrayOf(PackageManager.PERMISSION_GRANTED)))
        assertEquals(0, replies.size)
    }

    @Test fun anEngineDetachAnswersThePendingCall() {
        plugin.onAttachedToActivity(binding())
        val replies = callAndCollect("requestNotificationPermission")
        plugin.detach()
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf<Any?>(false), replies)
    }

    private fun installLauncherApp(pkg: String, label: String) {
        val app = ApplicationInfo().apply {
            packageName = pkg
            nonLocalizedLabel = label
        }
        val pm = shadowOf(context.packageManager)
        pm.installPackage(PackageInfo().apply { packageName = pkg; applicationInfo = app })
        val info = ResolveInfo().apply {
            activityInfo = android.content.pm.ActivityInfo().apply { packageName = pkg; applicationInfo = app; name = "$pkg.Main" }
        }
        pm.addResolveInfoForIntent(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), info)
    }

    @Test fun installedAppsListsLauncherAppsWithLabelsAndLeavesOutBoLui() {
        installLauncherApp("com.maybank2u.life", "MAE")
        installLauncherApp(context.packageName, "BoLui")
        @Suppress("UNCHECKED_CAST")
        val apps = messenger.call(device, "installedApps", null) as List<Map<String, Any?>>
        assertEquals(listOf("com.maybank2u.life"), apps.map { it["packageName"] })
        assertEquals("MAE", apps.single()["label"])
        // The icon is PNG bytes when the drawable renders (null when it does not).
        (apps.single()["icon"] as ByteArray?)?.let { icon ->
            assertEquals(listOf(0x89, 'P'.code, 'N'.code, 'G'.code), icon.take(4).map { it.toInt() and 0xFF })
        }
    }

    @Test fun appLabelsGiveThePackageNameForAnAppThatIsNotVisible() {
        installLauncherApp("com.maybank2u.life", "MAE")
        assertEquals(
            mapOf("x.y" to "x.y", "com.maybank2u.life" to "MAE"),
            messenger.call(device, "appLabels", mapOf("packages" to listOf("x.y", "com.maybank2u.life"))),
        )
    }

    @Test fun sdkIntGivesTheAndroidVersion() {
        assertEquals(34, messenger.call(device, "sdkInt"))
    }

    @Test @Config(sdk = [32]) fun notificationPermissionIsGrantedBeforeAndroid13WithNoDialog() {
        assertEquals(true, messenger.call(device, "notificationsAllowed"))
        assertEquals(true, messenger.call(device, "requestNotificationPermission"))
    }

    @Test fun aPermissionRequestWithNoActivityAnswersTheCurrentState() {
        assertEquals(false, messenger.call(device, "requestNotificationPermission"))
    }
}
