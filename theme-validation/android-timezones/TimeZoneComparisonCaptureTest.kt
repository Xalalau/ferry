package com.max1874.ferry

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.collectAsState
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.isDialog
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.unit.dp
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.net.HttpURLConnection
import java.net.URL
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Identical external fixture on upstream and candidate. Only production source changes. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w360dp-h900dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class TimeZoneComparisonCaptureTest {
    @get:Rule val compose = createComposeRule()
    private val isBase get() = System.getenv("FERRY_TIMEZONE_BASELINE") == "1"
    private val deviceJson = """{"id":"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","name":"Review phone","kind":"android","created_at":"2026-01-01T00:00:00Z"}"""
    private val content = FerryViewModelTest.MemoryContentStore()
    private fun client() = FerryClient(content, dispatcher = kotlinx.coroutines.Dispatchers.Unconfined, openConnection = { url ->
        val body = when (url.path) {
            "/api/v1/access/join" -> """{"device":$deviceJson,"token":"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ"}"""
            "/api/v1/session" -> """{"device":$deviceJson,"time_zone":"UTC","max_file_bytes":1073741824,"link_previews":false}"""
            "/api/v1/messages" -> """{"messages":[],"next_cursor":0}"""
            "/api/v1/settings/time-zone" -> """{"time_zone":"UTC"}"""
            "/api/v1/settings/file-limit" -> """{"max_file_bytes":1073741824}"""
            "/api/v1/settings/link-previews" -> """{"enabled":false}"""
            "/api/v1/settings/access" -> """{"password_required":false}"""
            else -> null
        }
        Connection(url, if (body == null) 404 else 200, body ?: """{"error":{"code":"not_found","message":"Unavailable in review fixture"}}""")
    })

    @Test fun settingsInsertionLight() = settings(false)
    @Test fun settingsInsertionDark() = settings(true)
    @Test fun sameUtcInstantsLight() = timeline(false)
    @Test fun sameUtcInstantsDark() = timeline(true)

    private fun settings(dark: Boolean) {
        val model = FerryViewModel(client(), FerryViewModelTest.MemoryCredentials(),
            FerryViewModelTest.MemorySettings(display = DisplayOptions()), content, "Review phone")
        compose.setContent { FerryTheme(darkTheme = dark) {
            SettingsScreen(model.state.collectAsState().value, model, onPickPhoto = {})
        } }
        compose.runOnIdle { model.updateServerAddress("http://ferry.example"); model.connect() }
        compose.waitUntil(10_000) { model.state.value.phase != ConnectionPhase.CONNECTING }
        compose.runOnIdle { assertEquals(model.state.value.statusMessage, ConnectionPhase.CONNECTED, model.state.value.phase) }
        compose.waitUntil(10_000) { model.state.value.sessionInfoLoaded }
        compose.runOnIdle { model.openSettings() }
        compose.waitUntil(10_000) { model.state.value.fileLimit.loaded && !model.state.value.linkPreviewPanel.busy }
        compose.onNodeWithText("Timeline & sending").performScrollTo().assertIsDisplayed()
        if (isBase) compose.onNodeWithText("Time display").assertDoesNotExist()
        else compose.onNodeWithText("Time display").assertIsDisplayed()
        compose.onNode(isDialog()).saveUiScreenshot("android-timezone-comparison-settings-" + mode(dark) + ".png")
        compose.runOnIdle { model.disconnect() }
    }

    private fun timeline(dark: Boolean) {
        val first = FerryMessage.Text("1".repeat(32), 1, "Review browser", DeviceKind.BROWSER,
            "2026-01-01T00:30:00Z", "Meeting notes saved just after midnight UTC.")
        val second = FerryMessage.Text("2".repeat(32), 2, "Review phone", DeviceKind.ANDROID,
            "2026-03-08T07:00:00Z", "The daylight saving change keeps the same instant.", isCurrentDevice = true)
        val model = FerryViewModel(FerryViewModelTest.FakeService(), FerryViewModelTest.MemoryCredentials(),
            FerryViewModelTest.MemorySettings(), content, "Review phone")
        val state = FerryUiState(phase = ConnectionPhase.CONNECTED, sessionInfoLoaded = true, deviceName = "Review phone",
            currentDevice = FerryDevice("a".repeat(32), "Review phone", DeviceKind.ANDROID, "2026-01-01T00:00:00Z"),
            messages = listOf(first, second), timelinePage = PagePosition(before = 0))
        compose.setContent { FerryTheme(darkTheme = dark) {
            Surface(Modifier.fillMaxSize().testTag("timezone-comparison-timeline"), color = MaterialTheme.colorScheme.background) {
                Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(20.dp)) {
                    MessageRow(first, state, model, onDownload = { _, _ -> })
                    MessageRow(second, state, model, onDownload = { _, _ -> })
                }
            }
        } }
        compose.onNodeWithText("00:30").assertIsDisplayed()
        compose.onNodeWithText("07:00").assertIsDisplayed()
        assertEquals("2026-01-01T00:30:00Z", first.createdAt)
        compose.onNodeWithTag("timezone-comparison-timeline")
            .saveUiScreenshot("android-timezone-comparison-timeline-" + mode(dark) + ".png")
    }

    private fun mode(dark: Boolean) = if (dark) "dark" else "light"

    private class Connection(url: URL, private val status: Int, private val response: String) : HttpURLConnection(url) {
        override fun connect() = Unit
        override fun disconnect() = Unit
        override fun usingProxy() = false
        override fun getResponseCode() = status
        override fun getContentType() = "application/json"
        override fun getInputStream() = ByteArrayInputStream(response.toByteArray())
        override fun getErrorStream() = if (status >= 400) inputStream else null
        override fun getOutputStream() = ByteArrayOutputStream()
    }
}
