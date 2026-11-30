package dev.fakebank

import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

/** Appendix C templates (TR-SIM-03 manual screen), kept in step with services/sim-worker. */
class TemplatesTest {
    private val cases = listOf(
        Triple("maybank_spent_at", mapOf("amount" to "12.50", "merchant" to "JAYA GROCER - PUBLIKA"), "Maybank" to "You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA. View details"),
        Triple("maybank_payment_of", mapOf("amount" to "15.00", "merchant" to "RESTORAN CONTOH"), "Maybank" to "Successful payment of RM 15.00 to RESTORAN CONTOH. REF: QR123456."),
        Triple("maybank_m2u_paid", mapOf("amount" to "8.00", "merchant" to "KEDAI RUNCIT AH SENG"), "Maybank" to "M2U: You have successfully paid RM8.00 to KEDAI RUNCIT AH SENG."),
        Triple("maybank_transferred", mapOf("amount" to "300.00", "name" to "HAFIZ BIN RAHMAN"), "Maybank" to "You've transferred RM 300.00 to HAFIZ BIN RAHMAN"),
        Triple("maybank_received_from", mapOf("amount" to "120.00", "name" to "SITI AISYAH"), "Maybank" to "You have received RM 120.00 from SITI AISYAH."),
        Triple("maybank_atm", mapOf("amount" to "100.00"), "Maybank" to "You have withdrawn RM 100.00 from an ATM."),
        Triple("maybank_limit_info", emptyMap(), "Maybank" to "Your new transfer limit of RM 5000.00 for Interbank Transfer will be reflected after 12 hour(s). Not you? Call Maybank now."),
        Triple("tng_paid_to", mapOf("amount" to "6.90", "merchant" to "ZUS COFFEE"), "Touch 'n Go eWallet" to "You have paid RM6.90 to ZUS COFFEE."),
        Triple("tng_transfer_success", mapOf("amount" to "30.00", "name" to "ALI BIN ABU"), "Touch 'n Go eWallet" to "Transfer Successful. RM 30.00 has been successfully transferred to ALI BIN ABU."),
        Triple("tng_received_from", mapOf("amount" to "25.00", "name" to "MEI LING"), "Touch 'n Go eWallet" to "RM 25.00 received from MEI LING."),
        Triple("tng_transferred_to_you", mapOf("amount" to "10.00", "name" to "Ali Bin Abu"), "Touch 'n Go eWallet" to "ALI BIN ABU has transferred RM 10.00 to you. Tap here to check the transaction details."),
        Triple("tng_reload", mapOf("amount" to "50.00"), "Touch 'n Go eWallet" to "RM50.00 has been reloaded to your Touch 'n Go eWallet balance."),
        Triple("tng_promo_gold", emptyMap(), "Touch 'n Go eWallet" to "Harga emas turun hari ini. Miliki emas mulai RM10 saja dengan TNG eWallet!"),
        Triple("grab_paid", mapOf("amount" to "18.40", "merchant" to "GrabFood - McDonald's"), "Grab" to "Payment of RM18.40 to GrabFood - McDonald's was successful."),
        Triple("grab_ride", mapOf("amount" to "12.00"), "Grab" to "Your ride receipt: RM12.00 charged to GrabPay."),
        Triple("gwallet_tap", mapOf("amount" to "12.50", "merchant" to "Jaya Grocer"), "Jaya Grocer" to "RM12.50 with Visa ••1234"),
        Triple("generic_credited", mapOf("amount" to "25.00"), "Generic Bank" to "RM 25.00 credited to your wallet."),
        Triple("generic_ambiguous", mapOf("amount" to "42.00"), "Generic Bank" to "Refund for payment RM 42.00 is on the way."),
    )

    @Test
    fun `TR-SIM-04 has all 18 Appendix C templates`() {
        assertEquals(18, Templates.all.size)
        assertEquals(18, Templates.all.map { it.id }.toSet().size)
        assertEquals(Templates.all.map { it.id }.sorted(), cases.map { it.first }.sorted())
    }

    @Test
    fun `renders every template`() {
        for ((id, vars, expected) in cases) {
            val r = Templates.render(id, vars)
            assertEquals(id, expected.first, r.title)
            assertEquals(id, expected.second, r.text)
        }
    }

    @Test
    fun `templates per flavor`() {
        assertEquals(7, Templates.forApp("maybank").size)
        assertEquals(6, Templates.forApp("tng").size)
        assertEquals(2, Templates.forApp("grab").size)
        assertEquals(listOf("gwallet_tap"), Templates.forApp("gwallet").map { it.id })
        assertEquals(2, Templates.forApp("generic").size)
        assertTrue(Templates.forApp("other").isEmpty())
    }

    @Test
    fun `placeholders and required vars`() {
        val pay = Templates.find("maybank_payment_of")!!
        assertEquals(setOf("amount", "merchant", "ref"), Templates.placeholders(pay))
        assertEquals(setOf("amount", "merchant"), Templates.requiredVars(pay))
        assertEquals(setOf("name", "amount"), Templates.placeholders(Templates.find("tng_transferred_to_you")!!))
        assertEquals(emptySet<String>(), Templates.requiredVars(Templates.find("tng_promo_gold")!!))
    }

    @Test
    fun `custom ref and last4, thousands separator, blank uses default`() {
        assertEquals(
            "Successful payment of RM 1,234.50 to X. REF: QR999.",
            Templates.render("maybank_payment_of", mapOf("amount" to "1,234.50", "merchant" to "X", "ref" to "999")).text,
        )
        assertEquals("RM1.00 with Visa ••9876", Templates.render("gwallet_tap", mapOf("amount" to "1.00", "merchant" to "M", "last4" to "9876")).text)
        assertEquals("RM1.00 with Visa ••1234", Templates.render("gwallet_tap", mapOf("amount" to "1.00", "merchant" to "M", "last4" to " ")).text)
    }

    @Test
    fun `rejects bad input`() {
        assertThrows(TemplateException::class.java) { Templates.render("nope", emptyMap()) }
        assertThrows(TemplateException::class.java) { Templates.render("tng_reload", emptyMap()) }
        assertThrows(TemplateException::class.java) { Templates.render("tng_reload", mapOf("amount" to "12.5")) }
        assertThrows(TemplateException::class.java) { Templates.render("tng_reload", mapOf("amount" to "abc")) }
        assertThrows(TemplateException::class.java) { Templates.render("tng_paid_to", mapOf("amount" to "1.00", "merchant" to "  ")) }
        assertThrows(TemplateException::class.java) { Templates.render("gwallet_tap", mapOf("amount" to "1.00", "merchant" to "M", "last4" to "12")) }
    }
}
