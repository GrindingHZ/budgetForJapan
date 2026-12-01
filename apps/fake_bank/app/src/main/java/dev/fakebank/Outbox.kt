package dev.fakebank

import org.json.JSONArray
import org.json.JSONException
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/** One item from GET /v1/outbox/<package> (TR-SIM-02). */
data class OutboxItem(
    val id: String,
    val title: String,
    val text: String,
    val groupSummary: Boolean = false,
    val repeat: Int = 1,
)

object OutboxJson {
    /** Parses the long-poll response body: a JSON array of items. Bad items are skipped. */
    @Throws(JSONException::class)
    fun parse(body: String): List<OutboxItem> {
        val trimmed = body.trim()
        if (trimmed.isEmpty()) return emptyList()
        val arr = JSONArray(trimmed)
        val out = ArrayList<OutboxItem>(arr.length())
        for (i in 0 until arr.length()) {
            val o = arr.optJSONObject(i) ?: continue
            val id = o.optString("id", "")
            val text = o.optString("text", "")
            if (id.isEmpty() || text.isEmpty()) continue
            val repeat = if (o.has("repeat") && !o.isNull("repeat")) o.optInt("repeat", 1) else 1
            out += OutboxItem(
                id = id,
                title = if (o.isNull("title")) "" else o.optString("title", ""),
                text = text,
                groupSummary = o.optBoolean("groupSummary", false),
                repeat = repeat.coerceIn(1, 5),
            )
        }
        return out
    }
}

/** Minimal HttpURLConnection client for sim-worker. */
class WorkerClient(baseUrl: String) {
    private val base = baseUrl.trim().trimEnd('/')

    fun outboxUrl(packageName: String, waitSeconds: Int): String =
        "$base/v1/outbox/${URLEncoder.encode(packageName, "UTF-8")}?wait=$waitSeconds"

    fun ackUrl(id: String): String = "$base/v1/outbox/${URLEncoder.encode(id, "UTF-8")}/ack"

    /** Blocks up to waitSeconds (server side); returns the next items, empty at timeout. */
    @Throws(IOException::class, JSONException::class)
    fun poll(packageName: String, waitSeconds: Int): List<OutboxItem> {
        val conn = open(outboxUrl(packageName, waitSeconds), "GET", readTimeoutMs = (waitSeconds + 15) * 1000)
        try {
            val code = conn.responseCode
            if (code != 200) throw IOException("outbox poll HTTP $code")
            return OutboxJson.parse(conn.inputStream.bufferedReader().use { it.readText() })
        } finally {
            conn.disconnect()
        }
    }

    @Throws(IOException::class)
    fun ack(id: String) {
        val conn = open(ackUrl(id), "POST", readTimeoutMs = 10_000)
        try {
            conn.doOutput = true
            conn.setRequestProperty("Content-Type", "application/json")
            conn.outputStream.use { it.write("{}".toByteArray()) }
            val code = conn.responseCode
            // 404: the worker restarted and forgot the item; nothing left to ack.
            if (code != 200 && code != 404) throw IOException("ack HTTP $code")
        } finally {
            conn.disconnect()
        }
    }

    private fun open(url: String, method: String, readTimeoutMs: Int): HttpURLConnection =
        (URL(url).openConnection() as HttpURLConnection).apply {
            requestMethod = method
            connectTimeout = 10_000
            readTimeout = readTimeoutMs
            useCaches = false
            setRequestProperty("Accept", "application/json")
        }
}
