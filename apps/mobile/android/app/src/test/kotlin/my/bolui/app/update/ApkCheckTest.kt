package my.bolui.app.update

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** TC-UPD-01: only this app's APK with the offered version is installed. */
class ApkCheckTest {
    private val bolui = "my.bolui.app"

    @Test fun tcUpd01RightPackageAndVersion() = assertTrue(ApkCheck.matches(bolui, 7, bolui, 7))

    @Test fun tcUpd01OtherPackageIsRefused() = assertFalse(ApkCheck.matches("com.evil.app", 7, bolui, 7))

    @Test fun tcUpd01OtherFlavorIsRefused() = assertFalse(ApkCheck.matches("my.bolui.app.dev", 7, bolui, 7))

    @Test fun tcUpd01OtherVersionIsRefused() = assertFalse(ApkCheck.matches(bolui, 6, bolui, 7))

    @Test fun notAnApkIsRefused() = assertFalse(ApkCheck.matches(null, null, bolui, 7))

    @Test fun anExpectedPackageThatIsNotTheInstalledAppIsRefused() =
        assertFalse(ApkCheck.matches("com.evil.app", 7, "com.evil.app", 7, installedPackage = bolui))
}
