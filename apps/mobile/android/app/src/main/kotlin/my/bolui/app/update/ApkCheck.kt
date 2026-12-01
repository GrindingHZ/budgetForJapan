package my.bolui.app.update

/** TC-UPD-01: the downloaded APK must be this app with exactly the offered version. Port of Koban ApkCheck. */
object ApkCheck {
    /**
     * True only when the archive is [expectedPackage] with [expectedVersionCode] and [expectedPackage] is the
     * installed app ([installedPackage]). Null archive values mean the file is not an APK.
     */
    fun matches(
        archivePackage: String?,
        archiveVersionCode: Long?,
        expectedPackage: String,
        expectedVersionCode: Int,
        installedPackage: String = expectedPackage,
    ): Boolean =
        expectedPackage == installedPackage &&
            archivePackage == expectedPackage &&
            archiveVersionCode == expectedVersionCode.toLong()
}
