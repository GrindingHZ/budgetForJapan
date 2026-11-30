package my.saku.app.update

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** TC-UPD-01: only this app's APK with the offered version is installed. */
class ApkCheckTest {
    private val saku = "my.saku.app"

    @Test fun tcUpd01RightPackageAndVersion() = assertTrue(ApkCheck.matches(saku, 7, saku, 7))

    @Test fun tcUpd01OtherPackageIsRefused() = assertFalse(ApkCheck.matches("com.evil.app", 7, saku, 7))

    @Test fun tcUpd01OtherFlavorIsRefused() = assertFalse(ApkCheck.matches("my.saku.app.dev", 7, saku, 7))

    @Test fun tcUpd01OtherVersionIsRefused() = assertFalse(ApkCheck.matches(saku, 6, saku, 7))

    @Test fun notAnApkIsRefused() = assertFalse(ApkCheck.matches(null, null, saku, 7))

    @Test fun anExpectedPackageThatIsNotTheInstalledAppIsRefused() =
        assertFalse(ApkCheck.matches("com.evil.app", 7, "com.evil.app", 7, installedPackage = saku))
}
