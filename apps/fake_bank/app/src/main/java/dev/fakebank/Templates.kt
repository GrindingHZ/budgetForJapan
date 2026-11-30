package dev.fakebank

/**
 * Appendix C notification templates, mirrored from services/sim-worker/src/templates.ts so the
 * manual screen (TR-SIM-03) works without the worker. Placeholders: {amount} {merchant} {name}
 * {NAME} (= name upper-cased) {ref} (default 123456) {last4} (default 1234).
 */
data class Template(
    val id: String,
    val app: String,
    val title: String,
    val text: String,
    val expected: String,
)

data class Rendered(val title: String, val text: String)

class TemplateException(message: String) : IllegalArgumentException(message)

object Templates {
    private const val MAYBANK = "Maybank"
    private const val TNG = "Touch 'n Go eWallet"
    private const val GRAB = "Grab"
    private const val GENERIC = "Generic Bank"

    val all: List<Template> = listOf(
        Template("maybank_spent_at", "maybank", MAYBANK, "You have SPENT RM {amount} AT {merchant}. View details", "Spent, business"),
        Template("maybank_payment_of", "maybank", MAYBANK, "Successful payment of RM {amount} to {merchant}. REF: QR{ref}.", "Spent"),
        Template("maybank_m2u_paid", "maybank", MAYBANK, "M2U: You have successfully paid RM{amount} to {merchant}.", "Spent"),
        Template("maybank_transferred", "maybank", MAYBANK, "You've transferred RM {amount} to {name}", "Spent, person"),
        Template("maybank_received_from", "maybank", MAYBANK, "You have received RM {amount} from {name}.", "Received"),
        Template("maybank_atm", "maybank", MAYBANK, "You have withdrawn RM {amount} from an ATM.", "Spent \"ATM withdrawal\""),
        Template("maybank_limit_info", "maybank", MAYBANK, "Your new transfer limit of RM 5000.00 for Interbank Transfer will be reflected after 12 hour(s). Not you? Call Maybank now.", "Card (not a payment)"),
        Template("tng_paid_to", "tng", TNG, "You have paid RM{amount} to {merchant}.", "Spent"),
        Template("tng_transfer_success", "tng", TNG, "Transfer Successful. RM {amount} has been successfully transferred to {name}.", "Spent, person"),
        Template("tng_received_from", "tng", TNG, "RM {amount} received from {name}.", "Received, person"),
        Template("tng_transferred_to_you", "tng", TNG, "{NAME} has transferred RM {amount} to you. Tap here to check the transaction details.", "Received, person"),
        Template("tng_reload", "tng", TNG, "RM{amount} has been reloaded to your Touch 'n Go eWallet balance.", "Own transfer"),
        Template("tng_promo_gold", "tng", TNG, "Harga emas turun hari ini. Miliki emas mulai RM10 saja dengan TNG eWallet!", "Card (not a payment)"),
        Template("grab_paid", "grab", GRAB, "Payment of RM{amount} to {merchant} was successful.", "Spent, business"),
        Template("grab_ride", "grab", GRAB, "Your ride receipt: RM{amount} charged to GrabPay.", "Spent \"Grab\", transport"),
        // Google Wallet: the merchant is the title; the body is amount + card.
        Template("gwallet_tap", "gwallet", "{merchant}", "RM{amount} with Visa ••{last4}", "Spent, shop from title"),
        Template("generic_credited", "generic", GENERIC, "RM {amount} credited to your wallet.", "Received, unknown format"),
        Template("generic_ambiguous", "generic", GENERIC, "Refund for payment RM {amount} is on the way.", "Direction unclear"),
    )

    private val defaults = mapOf("ref" to "123456", "last4" to "1234")
    private val placeholder = Regex("\\{([A-Za-z0-9_]+)\\}")
    private val amountRe = Regex("^(?:\\d{1,3}(?:,\\d{3})+|\\d+)\\.\\d{2}$")

    fun forApp(app: String): List<Template> = all.filter { it.app == app }

    fun find(id: String): Template? = all.firstOrNull { it.id == id }

    /** Canonical (lower-case) placeholder names used by a template. */
    fun placeholders(t: Template): Set<String> =
        (placeholder.findAll(t.title) + placeholder.findAll(t.text))
            .map { it.groupValues[1].let { n -> if (n == "NAME") "name" else n } }
            .toCollection(LinkedHashSet())

    /** Vars the user must fill (those without a default). */
    fun requiredVars(t: Template): Set<String> = placeholders(t).filterTo(LinkedHashSet()) { it !in defaults }

    fun render(id: String, vars: Map<String, String>): Rendered {
        val t = find(id) ?: throw TemplateException("unknown template \"$id\"")
        val values = HashMap<String, String>()
        for (key in placeholders(t)) {
            val v = vars[key]?.trim().takeUnless { it.isNullOrEmpty() } ?: defaults[key]
                ?: throw TemplateException("template \"$id\" needs $key")
            if (key == "amount" && !amountRe.matches(v)) {
                throw TemplateException("amount must look like 12.50 or 1,234.50")
            }
            if (key == "last4" && !Regex("^\\d{4}$").matches(v)) {
                throw TemplateException("last4 must be 4 digits")
            }
            values[key] = v
        }
        fun fill(src: String) = placeholder.replace(src) { m ->
            val raw = m.groupValues[1]
            if (raw == "NAME") values["name"].orEmpty().uppercase() else values[raw].orEmpty()
        }
        return Rendered(fill(t.title), fill(t.text))
    }
}
