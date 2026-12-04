package com.max1874.ferry

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.io.OutputStream
import java.net.HttpURLConnection
import java.net.URL
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The app against a Ferry server from before paged history: the view model over the real [FerryClient], whose
 * transport is [ReleasedServer], the HTTP surface of the released server (v1.0.5).
 */
@OptIn(ExperimentalCoroutinesApi::class)
class LegacyServerTest {
    private val feed = "/api/v1/messages?"

    @Test fun anOlderServersWholeFeedIsReadForwardAndShownOnceCaughtUp() = runTest {
        val server = ReleasedServer()
        val ids = (1..120).map { n -> if (n % 40 == 0) server.file("photo-$n.png", "image/png", ByteArray(n)) else server.text("Text $n") }
        server.recall(ids[9]); server.recall(ids[59]) // recalled and cleaned up long ago
        server.recall(ids[109], cleaned = false) // recalled, its row not removed yet
        val model = connect(server)

        val s = model.state.value
        assertTrue(s.legacyFeed); assertFalse(s.incompatible)
        assertEquals(ConnectionPhase.CONNECTED, s.phase); assertNull(s.statusMessage)
        assertEquals((1..120).filter { it !in setOf(10, 60, 110) }.map(Int::toLong), s.messages.map { it.sequence })
        assertEquals("photo-40.png", (s.messages.first { it.sequence == 40L } as FerryMessage.File).file.name)
        // The end of the history is confirmed: nothing earlier to page, and the composer is open.
        assertEquals(PagePosition(0), s.timelinePage); assertEquals(0, s.legacyRead)
        model.updateDraft("ready"); assertTrue(model.state.value.canSend)
        // What the server lacks is neither shown nor waited for.
        assertFalse(s.showsFavorites); assertFalse(s.showsExpiry); assertNull(s.favorites.pollCursor)
        assertEquals(false, s.tags.supported); assertFalse(s.tags.canSet); assertTrue(s.timelines.isEmpty()); assertNull(s.timelineError)
        assertEquals(ServerFeatures(), s.features); assertEquals(FerryFileLimit.DEFAULT_BYTES, s.maxFileBytes)

        // One history read tells the servers apart; then the plain feed, forward, until neither stream fills a page.
        assertEquals(listOf("GET ${feed}history=timeline&limit=50", "GET ${feed}after=0&after_retraction=0&limit=50",
            "GET ${feed}after=51&after_retraction=3&limit=50", "GET ${feed}after=102&after_retraction=3&limit=50"),
            server.calls.filter { it.target.startsWith("GET $feed") }.map { it.target })
        assertEquals(listOf("GET /api/v1/session", "GET /api/v1/tags", "GET /api/v1/timelines", "POST /api/v1/access/join"),
            server.calls.filterNot { it.target.startsWith("GET $feed") }.map { it.target }.sorted())
        model.disconnect()
    }

    @Test fun aSavedSessionOnAnOlderServerOpensTheSameWay() = runTest {
        val server = ReleasedServer()
        repeat(60) { server.text("Text ${it + 1}") }
        val origin = "http://10.0.0.2:42817"
        val dispatcher = StandardTestDispatcher(testScheduler)
        val model = FerryViewModel(FerryClient(Files(), dispatcher) { server.open(it) }, Credentials().apply { save(origin, server.token) },
            Settings(DisplayOptions(), origin, "Pixel"), Files(), "Android", this, dispatcher, elapsedMillis = { testScheduler.currentTime })
        model.start(); runCurrent()
        assertTrue(model.state.value.legacyFeed); assertEquals(ConnectionPhase.CONNECTED, model.state.value.phase)
        assertEquals((1L..60L).toList(), model.state.value.messages.map { it.sequence }); assertEquals(PagePosition(0), model.state.value.timelinePage)
        // The session is read first, as on any server; it names no capability, and the history read still decides.
        assertEquals(listOf("GET /api/v1/session", "GET ${feed}history=timeline&limit=50"), server.calls.take(2).map { it.target })
        assertEquals(listOf("GET ${feed}after=0&after_retraction=0&limit=50", "GET ${feed}after=50&after_retraction=0&limit=50"),
            server.calls.filter { "after=" in it.target }.map { it.target })
        assertEquals(listOf("GET /api/v1/tags", "GET /api/v1/timelines"), server.calls.filter { it.status >= 400 }.map { it.target }.sorted())
        model.disconnect()
    }

    @Test fun anOlderServerReceivesSendsSavesAndDeletesLive() = runTest {
        val server = ReleasedServer()
        val first = server.text("Text 1")
        val content = Files(mapOf("content://notes" to "hello".toByteArray(), "content://more" to "again".toByteArray()))
        // A default expiry kept from a newer server must not reach one that accepts only {"text"}.
        val model = connect(server, content, DisplayOptions(defaultExpiry = 3_600))
        assertEquals(0L, model.state.value.expiryChoice)

        val other = server.text("From the Mac")
        val photo = server.file("photo.png", "image/png", byteArrayOf(1, 2, 3))
        advanceTimeBy(2_000); runCurrent()
        assertEquals(listOf("Text 1", "From the Mac", "photo.png"), model.state.value.messages.map(::label))
        assertFalse(model.state.value.messages.first { it.id == other }.isCurrentDevice)

        server.recall(other) // another device deleted it
        advanceTimeBy(2_000); runCurrent()
        assertEquals(listOf("Text 1", "photo.png"), model.state.value.messages.map(::label))

        model.updateDraft("From the phone"); model.send(); runCurrent()
        assertNull(model.state.value.sendError); assertEquals("", model.state.value.draft)
        assertEquals(listOf("""{"text":"From the phone"}"""), server.texts)
        assertTrue(model.state.value.messages.last().isCurrentDevice)

        model.finishFilePick(model.beginFilePick(), listOf("content://notes", "content://more")); runCurrent()
        model.send(); runCurrent()
        assertNull(model.state.value.sendError); assertTrue(model.state.value.files.isEmpty())
        assertEquals(listOf("Text 1", "photo.png", "From the phone", "notes.txt", "more.txt"), model.state.value.messages.map(::label))
        assertEquals(listOf("hello", "again"), server.uploads.map { String(it) })

        val saved = model.state.value.messages.first { it.id == photo } as FerryMessage.File
        model.download(saved.file, saved.id, "content://saved"); runCurrent()
        assertEquals(listOf<Byte>(1, 2, 3), content.written.getValue("content://saved").toList())

        model.recall(model.state.value.messages.first { it.id == first }); runCurrent()
        assertEquals(listOf("photo.png", "From the phone", "notes.txt", "more.txt"), model.state.value.messages.map(::label))
        assertNull(model.state.value.sendError)

        // The next polls return the same rows and this device's own recall: nothing doubles or returns.
        advanceTimeBy(6_000); runCurrent()
        assertEquals(listOf("photo.png", "From the phone", "notes.txt", "more.txt"), model.state.value.messages.map(::label))
        assertTrue(server.calls.none { it.status >= 400 && it.target != "GET /api/v1/timelines" && it.target != "GET /api/v1/tags" })
        model.disconnect()
    }

    @Test fun anOlderServerIsNeverAskedAgainForWhatItRefused() = runTest {
        val server = ReleasedServer()
        val link = server.text("See https://example.com/page")
        val model = connect(server)
        val before = server.calls.size
        val row = model.state.value.messages.single { it.id == link } as FerryMessage.Text

        // Every way into a feature this server lacks, then two minutes of polling with the menu open.
        model.openFavorites(); model.openSearch(); model.toggleTypeFilter(SearchKind.MEDIA); model.loadEarlier(); model.loadMoreFavorites()
        model.loadTimelines(); model.openTags(); model.refreshTags(); model.openExport(); model.openClearHistory(); model.openAutoCleanup()
        model.beginEdit(row.id); model.setFavorite(row.id, true); model.setStorageHeaderVisible(true)
        assertNull(model.loadLinkPreview(row, "https://example.com/page"))
        model.openSettings(); runCurrent()
        model.linkPreviews(); runCurrent() // Retry must also stay local once the server is known to be old.
        advanceTimeBy(120_000); runCurrent()

        val s = model.state.value
        assertFalse(s.viewingFavorites); assertNull(s.search); assertNull(s.tagsPanel); assertNull(s.export); assertNull(s.clear)
        assertNull(s.autoCleanup); assertNull(s.edit); assertTrue(s.favorites.pending.isEmpty()); assertNull(s.serverStorage)
        assertFalse(s.canReadStorage); assertEquals(PagePosition(0), s.timelinePage)
        // Settings says what this server cannot do, without asking it; the access setting it does have is read.
        assertEquals("This server does not support changing the maximum file size.", s.fileLimit.error)
        assertEquals("This server does not support managing link previews.", s.linkPreviewSettings.error)
        assertFalse(s.linkPreviewSettings.loaded); assertFalse(s.display.serverLinkPreviews)
        assertFalse(s.integrations.aiSupported); assertEquals(false, s.access?.required)
        assertEquals(ConnectionPhase.CONNECTED, s.phase); assertNull(s.statusMessage); assertNull(s.sendError)

        val later = server.calls.drop(before)
        assertEquals(setOf("GET ${feed}after=1&after_retraction=0&limit=50", "GET /api/v1/settings/access"), later.map { it.target }.toSet())
        assertTrue(later.all { it.status == 200 })
        // The whole session: one refusal each from the two catalogs read while connecting, and one history read.
        assertEquals(listOf("GET /api/v1/tags", "GET /api/v1/timelines"), server.calls.filter { it.status >= 400 }.map { it.target }.sorted())
        assertEquals(1, server.calls.count { "history=" in it.target })
        model.closeSettings(); model.openDevices(); runCurrent()
        assertEquals(listOf("Pixel"), model.state.value.devices?.devices?.map { it.name })
        model.disconnect()
    }

    @Test fun anOlderServerAlertsFromItsOwnFeedAndItsCatalogIsNotPolled() = runTest {
        val server = ReleasedServer()
        server.text("Text 1")
        val host = Host(NotificationPrefs(newMessages = true))
        val model = connect(server, host = host)
        // Seeded where the walked feed ended: its history never alerts.
        assertEquals(1L, host.store.cursor("http://10.0.0.2:42817", ServerEndpoint.DEFAULT_TIMELINE)); assertTrue(host.posts.isEmpty())
        assertTrue(FerryProcess.watching) // The open app reads its only timeline itself; the background job defers to it.
        server.text("Unseen"); advanceTimeBy(2_000); runCurrent()
        assertEquals(listOf(FerryAlert(ServerEndpoint.DEFAULT_TIMELINE, false, "New message in Default")), host.posts)

        // Two catalog reads left while connecting, before the server's first history answer (the menu's and the
        // 15-second check's). That check then has no other timeline to read and never asks for a catalog again.
        fun catalogs() = server.calls.count { it.target == "GET /api/v1/timelines" }
        assertEquals(2, catalogs())
        advanceTimeBy(10 * NOTIFY_FOREGROUND_MS); runCurrent()
        assertEquals(2, catalogs()); assertTrue(FerryProcess.watching)
        assertTrue(server.calls.none { "live_only" in it.target || "limit=1" in it.target })
        assertEquals(1, host.posts.size)
        model.disconnect()
        assertFalse(FerryProcess.watching)
    }

    private fun label(message: FerryMessage) = when (message) { is FerryMessage.Text -> message.text; is FerryMessage.File -> message.file.name }

    private fun TestScope.connect(server: ReleasedServer, content: Files = Files(), display: DisplayOptions = DisplayOptions(),
                                  host: NotificationHost? = null): FerryViewModel {
        val dispatcher = StandardTestDispatcher(testScheduler)
        val client = FerryClient(content, dispatcher) { server.open(it) }
        val model = FerryViewModel(client, Credentials(), Settings(display), content, "Android", this, dispatcher,
            elapsedMillis = { testScheduler.currentTime })
        host?.let(model::attachNotifications)
        model.updateServerAddress("http://10.0.0.2:42817")
        model.connect()
        runCurrent()
        return model
    }

    private class Credentials : CredentialStore {
        private val values = mutableMapOf<String, String>()
        override fun token(origin: String) = values[origin]
        override fun save(origin: String, token: String) { values[origin] = token }
        override fun remove(origin: String) { values.remove(origin) }
    }

    private class Settings(override var display: DisplayOptions, override var origin: String? = null, override var deviceName: String? = null) : SettingsStore {
        private var record: String? = null
        override fun read() = record
        override fun replace(record: String?) { this.record = record }
    }

    private class Host(prefs: NotificationPrefs) : NotificationHost {
        override val store = MemoryNotificationStore().also { it.prefs = prefs }
        val posts = mutableListOf<FerryAlert>()
        override fun allowed() = true
        override fun requestable() = false
        override fun post(origin: String, alerts: List<FerryAlert>) { posts += alerts }
        override fun dismiss(timeline: String?) = Unit
        override fun startAgentWait(wait: AgentWait) = Unit
        override fun stopAgentWait() = Unit
        override fun scheduleChecks(enabled: Boolean) = Unit
    }

    private class Files(private val sources: Map<String, ByteArray> = emptyMap()) : ContentStore {
        val written = mutableMapOf<String, ByteArray>()
        override suspend fun describe(uri: String) = SelectedContent(uri, uri.substringAfterLast('/') + ".txt", "text/plain", sources.getValue(uri).size.toLong())
        override fun open(uri: String): InputStream = ByteArrayInputStream(sources.getValue(uri))
        override fun create(uri: String): OutputStream = object : ByteArrayOutputStream() {
            override fun close() { written[uri] = toByteArray(); super.close() }
        }
        override fun delete(uri: String): Boolean { written.remove(uri); return true }
    }
}

/**
 * The released Ferry server (v1.0.5) as HTTP, in memory. Routes, statuses and JSON are those of
 * `internal/ferry/server.go` and `api/openapi.yaml` at that tag, as the server built from it answers: no capability
 * header, unknown query parameters ignored, a text body of exactly `{"text"}`, and the Go mux's plain-text 404 and
 * 405 for everything it does not route.
 */
internal class ReleasedServer {
    class Call(val target: String, val status: Int)
    private class Reply(val status: Int, val type: String, val body: ByteArray)
    private class Row(val id: String, val sequence: Long, val mine: Boolean, val text: String?, val name: String?, val type: String?, val bytes: ByteArray?)

    val calls = mutableListOf<Call>()
    /** Bodies of the accepted text sends, as received. */
    val texts = mutableListOf<String>()
    val uploads = mutableListOf<ByteArray>()
    val token: String = java.util.Base64.getUrlEncoder().withoutPadding().encodeToString(ByteArray(32) { 7 })
    private val device = """{"id":"289c1ee5b4bcf14cb1641f50c2811f0f","name":"Pixel","kind":"android","created_at":"2026-12-01T01:18:54.982436673Z"}"""
    private val rows = mutableListOf<Row>() // live rows, by sequence
    private val recalls = mutableListOf<String>() // a recall's sequence is its position, from 1
    private var sequence = 0L

    /** A message from another device. */
    fun text(text: String): String = add(text, null, null, null, mine = false)
    fun file(name: String, type: String, bytes: ByteArray): String = add(null, name, type, bytes, mine = false)

    /** Another device's recall. [cleaned] false: recorded, with the row not removed yet. */
    fun recall(id: String, cleaned: Boolean = true) {
        if (id !in recalls) recalls += id
        if (cleaned) rows.removeAll { it.id == id }
    }

    fun open(url: URL): HttpURLConnection = object : HttpURLConnection(url) {
        private val sent = ByteArrayOutputStream()
        private var reply: Reply? = null
        private fun reply() = reply ?: answer(requestMethod, url, getRequestProperty("Authorization"), getRequestProperty("Content-Type"), sent.toByteArray())
            .also { reply = it; calls += Call("$requestMethod ${url.file}", it.status) }
        override fun connect() = Unit
        override fun disconnect() = Unit
        override fun usingProxy() = false
        override fun getOutputStream(): OutputStream = sent
        override fun getResponseCode() = reply().status
        override fun getContentType() = reply().type
        override fun getInputStream(): InputStream = ByteArrayInputStream(reply().body)
        override fun getErrorStream(): InputStream? = if (reply().status in 200..299) null else ByteArrayInputStream(reply().body)
        override fun getHeaderField(name: String?): String? = if (name == "Content-Length") reply().body.size.toString() else null
    }

    private fun add(text: String?, name: String?, type: String?, bytes: ByteArray?, mine: Boolean): String {
        val row = Row("%032x".format(++sequence), sequence, mine, text, name, type, bytes)
        rows += row
        return row.id
    }

    private fun json(status: Int, body: String) = Reply(status, "application/json", body.toByteArray())
    private fun plain(status: Int, body: String) = Reply(status, "text/plain; charset=utf-8", body.toByteArray())
    private fun error(status: Int, code: String, message: String) = json(status, """{"error":{"code":"$code","message":"$message"}}""")

    private fun Row.json() = """{"id":"$id","sequence":$sequence,"kind":"${if (text != null) "text" else "file"}",""" +
        """"sender_name":"${if (mine) "Pixel" else "Mac"}","sender_kind":"${if (mine) "android" else "mac"}",""" +
        """"is_current_device":$mine,"created_at":"2026-12-01T01:19:06.502196241Z",""" +
        if (text != null) """"text":${JSONObject.quote(text)}}"""
        else """"file":{"name":${JSONObject.quote(name)},"media_type":"$type","size":${bytes!!.size},"download_url":"/api/v1/files/$id"}}"""

    private fun answer(method: String, url: URL, authorization: String?, contentType: String?, sent: ByteArray): Reply {
        val path = url.path
        if (method == "POST" && path == "/api/v1/access/join") return json(201, """{"device":$device,"token":"$token"}""")
        if (authorization != "Bearer $token") return error(401, "unauthorized", "connect this device to Ferry")
        val message = Regex("^/api/v1/messages/([^/]+)$").matchEntire(path)?.groupValues?.get(1)
        val file = Regex("^/api/v1/files/([^/]+)$").matchEntire(path)?.groupValues?.get(1)
        return when {
            method == "GET" && path == "/api/v1/session" -> json(200, """{"device":$device}""")
            method == "GET" && path == "/api/v1/messages" -> feed(url.query.orEmpty())
            method == "POST" && path == "/api/v1/messages/text" -> createText(contentType, sent)
            method == "POST" && path == "/api/v1/messages/file" -> createFile(contentType, sent)
            method == "DELETE" && message != null ->
                if (rows.none { it.id == message } && message !in recalls) error(404, "not_found", "message was not found")
                else { recall(message); json(200, """{"retracted_id":"$message"}""") }
            method == "GET" && file != null -> rows.find { it.id == file && it.bytes != null }?.let { Reply(200, it.type!!, it.bytes!!) }
                ?: error(404, "not_found", "file was not found")
            method == "GET" && path == "/api/v1/settings/access" -> json(200, """{"password_required":false}""")
            method == "GET" && path == "/api/v1/devices" -> json(200, """{"devices":[$device]}""")
            // A path the mux routes for another method only.
            message != null || file != null || path in setOf("/api/v1/session", "/api/v1/messages", "/api/v1/devices", "/api/v1/settings/access") ->
                plain(405, "Method Not Allowed\n")
            else -> plain(404, "404 page not found\n")
        }
    }

    /** `history`, `live_only` and every other parameter this server never knew are ignored, as its handler does. */
    private fun feed(query: String): Reply {
        val values = query.split('&').filter { it.isNotEmpty() }.associate { it.substringBefore('=') to it.substringAfter('=', "") }
        fun cursor(key: String): Long? = values[key].let { if (it == null) 0L else it.toLongOrNull()?.takeIf { n -> n >= 0 } }
        val after = cursor("after") ?: return error(400, "invalid_request", "after must be a non-negative integer")
        val limit = values["limit"].let { if (it == null) 100 else it.toIntOrNull()?.takeIf { n -> n in 1..200 } }
            ?: return error(400, "invalid_request", "limit must be an integer from 1 to 200")
        val afterRetraction = cursor("after_retraction") ?: return error(400, "invalid_request", "after_retraction must be a non-negative integer")
        val page = rows.filter { it.sequence > after }.take(limit)
        val gone = recalls.withIndex().filter { it.index + 1 > afterRetraction }.take(limit)
        return json(200, """{"messages":[${page.joinToString(",") { it.json() }}],"next_cursor":${page.lastOrNull()?.sequence ?: after},""" +
            """"next_retraction_cursor":${gone.lastOrNull()?.let { it.index + 1 } ?: afterRetraction},""" +
            """"retracted_ids":[${gone.joinToString(",") { "\"${it.value}\"" }}]}""")
    }

    private fun createText(contentType: String?, sent: ByteArray): Reply {
        if (contentType?.substringBefore(';')?.trim() != "application/json") {
            return error(415, "unsupported_media_type", "Content-Type must be application/json")
        }
        val body = String(sent)
        val request = runCatching { JSONObject(body) }.getOrNull()
        val text = request?.opt("text") as? String
        if (request == null || request.keys().asSequence().toSet() != setOf("text") || text == null) {
            return error(400, "invalid_request", "request body must contain only text")
        }
        if (text.isBlank()) return error(400, "invalid_request", "text must contain a non-whitespace character")
        texts += body
        add(text, null, null, null, mine = true)
        return json(201, rows.last().json())
    }

    /** One `file` part and nothing else; headers such as a batch ID that this server never read change nothing. */
    private fun createFile(contentType: String?, sent: ByteArray): Reply {
        val invalid = error(400, "invalid_request", "request must be multipart form data")
        val boundary = contentType?.takeIf { it.startsWith("multipart/form-data; boundary=") }?.substringAfter("boundary=") ?: return invalid
        val body = String(sent, Charsets.ISO_8859_1)
        val head = "--$boundary\r\n"
        val tail = "\r\n--$boundary--\r\n"
        if (!body.startsWith(head) || !body.endsWith(tail)) return invalid
        val headers = body.substring(head.length).substringBefore("\r\n\r\n")
        val name = Regex("""name="file"; filename="([^"]*)"""").find(headers)?.groupValues?.get(1)
            ?: return error(400, "invalid_request", "file is required")
        val type = Regex("Content-Type: (.+)").find(headers)?.groupValues?.get(1)?.trim() ?: "application/octet-stream"
        val bytes = body.substring(head.length + headers.length + 4, body.length - tail.length).toByteArray(Charsets.ISO_8859_1)
        uploads += bytes
        add(null, name, type, bytes, mine = true)
        return json(201, rows.last().json())
    }
}
