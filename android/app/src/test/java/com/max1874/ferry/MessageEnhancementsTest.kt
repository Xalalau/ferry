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

    @Test fun forwardDestinationsIncludeManagedTimelineAndExcludeOnlyTheSource() {
        val default = TimelineInfo("default", "Default")
        val work = TimelineInfo("c".repeat(32), "Work")
        val agent = TimelineInfo("b".repeat(32), "Agent", protected = true)
        assertEquals(listOf(work, agent), forwardDestinations(listOf(default, work, agent), default.id))
        assertEquals(listOf(default, work), forwardDestinations(listOf(default, work, agent), agent.id))
        assertTrue(forwardDestinations(listOf(default), default.id).isEmpty())
    }
}
