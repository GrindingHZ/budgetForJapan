package my.bolui.app

import java.io.File
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element

/**
 * TC-NET-01 / TR-NET-03: reads the manifest and the network security config of each flavor
 * (a flavor file overrides the main one) and fails if staging or prod allow clear text.
 * Plain JUnit: the working directory of a unit test is the app module.
 */
class NetworkSecurityConfigTest {
    private val src = File("src")

    private fun parse(file: File): Element =
        DocumentBuilderFactory.newInstance().apply { isNamespaceAware = true }
            .newDocumentBuilder().parse(file).documentElement

    /** The config the flavor's APK gets: the flavor's own file, else main. */
    private fun configOf(flavor: String): Element {
        val own = File(src, "$flavor/res/xml/network_security_config.xml")
        return parse(if (own.exists()) own else File(src, "main/res/xml/network_security_config.xml"))
    }

    private fun Element.children(tag: String): List<Element> {
        val list = getElementsByTagName(tag)
        return (0 until list.length).map { list.item(it) as Element }
    }

    private fun cleartextDomains(config: Element): List<String> =
        config.children("domain-config")
            .filter { it.getAttribute("cleartextTrafficPermitted") == "true" }
            .flatMap { it.children("domain") }
            .map { it.textContent.trim() }

    private fun baseAllowsCleartext(config: Element): Boolean =
        config.children("base-config").any { it.getAttribute("cleartextTrafficPermitted") != "false" }

    @Test fun theManifestUsesTheConfigAndNeverAllowsClearTextGlobally() {
        for (path in listOf("main", "debug", "profile", "dev", "staging", "prod")) {
            val manifest = File(src, "$path/AndroidManifest.xml")
            if (!manifest.exists()) continue
            assertFalse(path, manifest.readText().contains("usesCleartextTraffic=\"true\""))
        }
        val main = parse(File(src, "main/AndroidManifest.xml"))
        val app = main.children("application").single()
        assertEquals("@xml/network_security_config", app.getAttribute("android:networkSecurityConfig"))
    }

    @Test fun stagingAndProdAllowHttpsOnlyWithSystemCertificates() {
        for (flavor in listOf("staging", "prod")) {
            val config = configOf(flavor)
            assertEquals(flavor, emptyList<String>(), cleartextDomains(config))
            assertTrue(flavor, config.children("domain-config").isEmpty())
            assertFalse(flavor, baseAllowsCleartext(config))
            assertTrue(flavor, config.children("debug-overrides").isEmpty())
            val sources = config.children("certificates").map { it.getAttribute("src") }
            assertEquals(flavor, listOf("system"), sources)
        }
    }

    @Test fun devAllowsClearTextOnlyToTheEmulatorHostAndLocalhost() {
        val config = configOf("dev")
        assertEquals(listOf("10.0.2.2", "localhost"), cleartextDomains(config))
        assertFalse(baseAllowsCleartext(config))
        val userCas = config.children("debug-overrides").flatMap { it.children("certificates") }.map { it.getAttribute("src") }
        assertEquals(listOf("user"), userCas)
    }

    @Test fun theMainManifestHasNoQueryAllPackages() {
        val text = File(src, "main/AndroidManifest.xml").readText()
        assertFalse(text.contains("QUERY_ALL_PACKAGES"))
        for (pkg in listOf("com.maybank2u.life", "my.com.tngdigital.ewallet", "com.grabtaxi.passenger", "com.google.android.apps.walletnfcrel", "dev.fakebank.generic")) {
            assertTrue(pkg, text.contains("<package android:name=\"$pkg\" />"))
        }
    }
}
