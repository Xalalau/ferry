package com.max1874.ferry

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsNotDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Head-only behavior contract; the shared comparison fixture never assumes this new UI exists upstream. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w360dp-h1000dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class NavigationBrandUiTest {
    @get:Rule val compose = createComposeRule()
    private var host: ThemeReviewAppHost? = null
    @After fun releasePickerRegistrations() { host?.close() }
    private val model = FerryViewModel(
        FerryViewModelTest.FakeService(), FerryViewModelTest.MemoryCredentials(),
        FerryViewModelTest.MemorySettings(), FerryViewModelTest.MemoryContentStore(), "Review phone",
    )

    @Test fun compactTimelineKeepsTheBrandInsideItsOpenMenuInBothThemes() {
        val dark = mutableStateOf(false)
        val app = ThemeReviewAppHost(model).also { host = it }
        val state = FerryUiState(deviceName = "Review phone", serverAddress = "https://ferry.example",
            currentDevice = FerryDevice("review-phone", "Review phone", DeviceKind.ANDROID, "2026-12-10T12:00:00Z"),
            phase = ConnectionPhase.CONNECTED, sessionInfoLoaded = true, timelinePage = PagePosition(before = 0),
            display = DisplayOptions(showStorageIndicator = false))
        compose.setContent {
            Box(Modifier.fillMaxSize()) {
                FerryApp(model = model, dropTargetVisible = false, pickers = app.pickers,
                    state = state.copy(display = state.display.copy(theme = if (dark.value) ThemeChoice.Dark else ThemeChoice.Light)),
                    onCamera = {})
            }
        }
        for (mode in listOf(false, true)) {
            compose.runOnIdle { dark.value = mode }
            compose.onNodeWithText("FerryDrop").assertIsNotDisplayed()
            compose.onNodeWithContentDescription("Open menu").assertIsDisplayed().performClick()
            compose.onNodeWithText("FerryDrop").assertIsDisplayed()
            compose.onNodeWithText("Review phone").assertIsDisplayed()
            compose.onNodeWithText("Settings").performClick()
            compose.onNodeWithText("FerryDrop").assertIsNotDisplayed()
            compose.onNodeWithContentDescription("More options").assertIsDisplayed()
        }
    }

    @Test fun anUnavailableProfileUsesDeviceIdentityAndKeepsItsAction() {
        val state = mutableStateOf(FerryUiState(deviceName = "", display = DisplayOptions(showStorageIndicator = false)))
        var closed = 0
        compose.setContent { FerryTheme { NavigationMenu(state.value, model, open = false, close = { closed++ }) } }
        compose.onAllNodesWithText("FerryDrop").assertCountEquals(1)
        compose.onNodeWithText("This device").assertIsDisplayed().performClick()
        compose.runOnIdle { assertEquals(1, closed); state.value = state.value.copy(deviceName = "Review phone") }
        compose.onNodeWithText("Review phone").assertIsDisplayed()
        compose.onAllNodesWithText("FerryDrop").assertCountEquals(1)
        compose.runOnIdle { state.value = state.value.copy(display = state.value.display.copy(aliasConfigured = true, alias = "Harbour phone")) }
        compose.onNodeWithText("Harbour phone").assertIsDisplayed()
    }
}
