package dev.fakebank

import org.json.JSONException
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

/** TR-SIM-02 long-poll body parsing. */
class OutboxJsonTest {
    @Test
    fun `parses items with optional flags`() {
        val body = """
            [
              {"id":"a1","title":"Maybank","text":"You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA. View details"},
              {"id":"b2","title":"Touch 'n Go eWallet","text":"You have paid RM6.90 to ZUS COFFEE.","repeat":2,"groupSummary":true},
              {"id":"c3","title":"Jaya Grocer","text":"RM12.50 with Visa ••1234","extra":"ignored"}
            ]
        """.trimIndent()
        assertEquals(
            listOf(
                OutboxItem("a1", "Maybank", "You have SPENT RM 12.50 AT JAYA GROCER - PUBLIKA. View details"),
                OutboxItem("b2", "Touch 'n Go eWallet", "You have paid RM6.90 to ZUS COFFEE.", groupSummary = true, repeat = 2),
                OutboxItem("c3", "Jaya Grocer", "RM12.50 with Visa ••1234"),
            ),
            OutboxJson.parse(body),
        )
    }

    @Test
    fun `empty array and empty body give no items`() {
        assertEquals(emptyList<OutboxItem>(), OutboxJson.parse("[]"))
        assertEquals(emptyList<OutboxItem>(), OutboxJson.parse("  "))
    }

    @Test
    fun `skips items without id or text, clamps repeat, tolerates nulls`() {
        val body = """[{"title":"x","text":"t"},{"id":"x","title":"x"},{"id":"ok","title":null,"text":"t","repeat":99,"groupSummary":null},{"id":"r","text":"t","repeat":null}, 5]"""
        assertEquals(
            listOf(OutboxItem("ok", "", "t", repeat = 5), OutboxItem("r", "", "t")),
            OutboxJson.parse(body),
        )
    }

    @Test
    fun `invalid json throws`() {
        assertThrows(JSONException::class.java) { OutboxJson.parse("{\"id\":1}") }
        assertThrows(JSONException::class.java) { OutboxJson.parse("not json") }
    }

    @Test
    fun `worker urls`() {
        val c = WorkerClient("http://10.0.2.2:7070/")
        assertEquals("http://10.0.2.2:7070/v1/outbox/com.maybank2u.life?wait=25", c.outboxUrl("com.maybank2u.life", 25))
        assertEquals("http://10.0.2.2:7070/v1/outbox/abc-1/ack", c.ackUrl("abc-1"))
    }

    @Test
    fun `notification ids are stable and positive`() {
        val id = NotificationPoster.notificationId("4ea38923-c77f-4441-ac3f-cbfd3c9942d4")
        assertEquals(id, NotificationPoster.notificationId("4ea38923-c77f-4441-ac3f-cbfd3c9942d4"))
        assert(id >= 1000)
    }
}
