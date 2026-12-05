package com.max1874.ferry

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class MessageEnhancementsTest {
    private val id = "a".repeat(32)
    private val url = "https://github.com/max1874/ferry/issues/5"
    private fun message() = FerryMessage.Text(id, 1, "Browser", DeviceKind.BROWSER, "2026-12-05T12:00:00Z", url)

    @Test fun removingOnlyAPreviewIsAnEditAndStillRequiresTheReviewedVersion() {
        val original = message()
        val removed = MessageEdit(id, 0, original.text, dismissedPreviews = setOf(url))
        assertTrue(removed.canSave(original))
        assertFalse(removed.copy(saving = true).canSave(original))
        assertFalse(removed.canSave(original.copy(editSequence = 1)))
        assertFalse(removed.copy(base = 1).canSave(original.copy(editSequence = 1, dismissedPreviews = setOf(url))))
        val body = JSONObject(FerryJson.editBody(original.text, 0, setOf(url)).toString(Charsets.UTF_8))
        assertEquals(original.text, body.getString("text"))
        assertEquals(url, body.getJSONArray("dismissed_previews").getString(0))
        assertFalse(JSONObject(FerryJson.editBody("legacy", 0).toString(Charsets.UTF_8)).has("dismissed_previews"))
    }

    private fun revision(sequence: Long, text: String) = JSONObject().put("edit_sequence", sequence)
        .put("text", text).put("edited_by", "Pixel").put("edited_at", "2026-12-05T12:00:00Z")
    private fun page(rows: List<JSONObject>, more: Boolean = false, next: Long = 0) = JSONObject()
        .put("message_id", id).put("current_edit_sequence", 9).put("revisions", JSONArray(rows))
        .put("has_more", more).put("next_before", next)

    @Test fun historyAcceptsCurrentAndOriginalAndRejectsWrongMessageOrBadPagination() {
        val parsed = TextHistoryJson.decode(page(listOf(revision(9, "new"), revision(0, "old"))).toString().toByteArray(), id)
        assertEquals(listOf("new", "old"), parsed.revisions.map { it.text })
        assertEquals(9L, parsed.currentSequence)
        val old = revision(0, "baseline").apply { remove("edited_at") }
        assertNull(TextHistoryJson.decode(page(listOf(old)).toString().toByteArray(), id, 9).revisions.single().editedAt)
        for (bad in listOf(
            page(listOf(revision(0, "old"), revision(9, "new"))),
            page(listOf(revision(9, "new"))).put("message_id", "b".repeat(32)),
            page(listOf(revision(9, "new")), more = true, next = 8),
            page(listOf(revision(0, "old")), more = true),
            page(listOf(revision(9, "new"))).put("has_more", "false"),
        )) assertTrue(runCatching { TextHistoryJson.decode(bad.toString().toByteArray(), id) }.exceptionOrNull() is FerryProtocolException)
        assertTrue(runCatching { TextHistoryJson.decode(page(listOf(revision(9, "new"))).toString().toByteArray(), id, 9) }.isFailure)
    }

    @Test fun muteIsScopedToServerAndSuppressesAgentAndPreparedAlerts() {
        val origin = "http://ferry.local"
        val other = "http://other.local"
        val managed = TimelineInfo("b".repeat(32), "Agent", protected = true)
        val normal = TimelineInfo("default", "Default")
        val all = NotificationPrefs(newMessages = true)
        val muted = all.toggleTimeline(managed, origin).toggleTimeline(normal, origin)
        assertEquals(muted, NotificationPrefs.decode(muted.encode()))
        assertFalse(muted.watches(managed, origin))
        assertFalse(muted.messagesFrom(normal.id, origin))
        assertTrue(muted.watches(managed, other))
        assertTrue(muted.messagesFrom(normal.id, other))
        assertNull(alertFor(message().copy(agent = true), managed, muted, false, false, origin))
        assertNull(NotificationDelivery(muted, false, origin).prepare(FerryAlert(managed.id, true, "The Agent replied")))
        assertNull(NotificationDelivery(muted, false, origin).prepare(FerryAlert(normal.id, false, "New message")))
        val selected = NotificationPrefs(agentReplies = false, newMessages = true, timelines = NotifyScope.Selected)
        assertFalse(selected.watches(normal, origin))
        val restored = selected.toggleTimeline(normal, origin)
        assertTrue(restored.watches(normal, origin))
        assertTrue(normal.id in restored.selected)
    }

    @Test fun dismissingAVideoAlsoHidesEquivalentTokensWithoutChangingTheirNavigation() {
        val shared = "https://youtu.be/dQw4w9WgXcQ?t=10"
        val watch = "https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=25"
        val other = "https://www.youtube.com/watch?v=abcdefghijk"
        val link = messageLinks(watch).single()
        assertTrue(previewIsDismissed(link, setOf(shared)))
        assertEquals(watch, link.url)
        assertFalse(previewIsDismissed(messageLinks(other).single(), setOf(shared)))
        assertFalse(previewIsDismissed(messageLinks("https://github.com/max1874/ferry/issues/6").single(), setOf(url)))
        val repo = "https://github.com/Max1874/Ferry/"
        assertTrue(previewIsDismissed(messageLinks("https://github.com/max1874/ferry").single(), setOf(repo)))
        assertFalse(previewIsDismissed(messageLinks(url).single(), setOf(repo)))
        assertFalse(previewIsDismissed(messageLinks("$url?view=all").single(), setOf(url)))
    }

    @Test fun forwardDestinationsIncludeManagedTimelineAndExcludeOnlyTheSource() {
        val default = TimelineInfo("default", "Default")
        val work = TimelineInfo("c".repeat(32), "Work")
        val agent = TimelineInfo("b".repeat(32), "Agent", protected = true)
        assertEquals(listOf(work, agent), forwardDestinations(listOf(default, work, agent), default.id))
        assertEquals(listOf(default, work), forwardDestinations(listOf(default, work, agent), agent.id))
        assertTrue(forwardDestinations(listOf(default), default.id).isEmpty())
    }
}
