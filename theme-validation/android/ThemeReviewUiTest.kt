package com.max1874.ferry

import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.assertIsEnabled
import androidx.compose.ui.test.hasAnyDescendant
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.hasScrollAction
import androidx.compose.ui.test.performSemanticsAction
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.test.assertIsNotEnabled
import androidx.compose.ui.test.assertIsSelected
import androidx.compose.ui.test.isDialog
import androidx.compose.ui.test.isPopup
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.longClick
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performScrollTo
import androidx.compose.ui.test.performTouchInput
import androidx.compose.ui.unit.dp
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/**
 * Real production components with synthetic content, rendered by Robolectric Native Graphics.
 * The CI comparison reuses this exact fixture on the upstream base and the reviewed head.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w360dp-h1000dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class ThemeReviewUiTest {
    @get:Rule val compose = createComposeRule()
    private val dark = mutableStateOf(false)
    private var appHost: ThemeReviewAppHost? = null
    @After fun releasePickerRegistrations() { appHost?.close() }
    private val model = FerryViewModel(
        FerryViewModelTest.FakeService(), FerryViewModelTest.MemoryCredentials(),
        FerryViewModelTest.MemorySettings(), FerryViewModelTest.MemoryContentStore(), "Review phone",
    )
    private val incoming = FerryMessage.Text("1".repeat(32), 1, "Review browser", DeviceKind.BROWSER,
        "2026-12-10T12:00:00Z", "The ferry leaves at noon. Meet by the harbour.", tags = listOf("a".repeat(32)))
    private val outgoing = FerryMessage.Text("2".repeat(32), 2, "Review phone", DeviceKind.ANDROID,
        "2026-12-10T12:01:00Z", "I’ll bring the map and the picnic.", isCurrentDevice = true, tags = listOf("b".repeat(32)))
    private val grouped = TimelineEntry.Batch("review-batch", (1..2).map {
        FerryMessage.File("file-$it", it + 2L, "Review phone", DeviceKind.ANDROID, "2026-12-10T12:02:00Z",
            FerryFile("Map-$it.txt", "text/plain", 2048, "/review-file-$it"), isCurrentDevice = true,
            batchId = "review-batch", tags = listOf("b".repeat(32)))
    })
    private val base = FerryUiState(
        deviceName = "Review phone",
        serverAddress = "https://ferry.example",
        currentDevice = FerryDevice("review-phone", "Review phone", DeviceKind.ANDROID, "2026-12-10T12:00:00Z"),
        phase = ConnectionPhase.CONNECTED,
        sessionInfoLoaded = true,
        timelinePage = PagePosition(before = 0),
        editSupported = true,
        messages = listOf(incoming, outgoing),
        favorites = Favorites(pollCursor = 0),
        tags = Tags(catalog = TagCatalog("initial", listOf(
            TagInfo("a".repeat(32), "Travel", TagColor.CORAL, TagScope.ALL),
            TagInfo("b".repeat(32), "Ready", TagColor.GREEN, TagScope.ALL),
        )), pollCursor = 0),
        display = DisplayOptions(automaticImages = false, showStorageIndicator = false),
    )

    private fun show(content: @Composable () -> Unit) {
        compose.setContent {
            FerryTheme(darkTheme = dark.value) {
                Surface(Modifier.fillMaxSize().testTag("theme-review-scene"),
                    color = MaterialTheme.colorScheme.background, contentColor = MaterialTheme.colorScheme.onBackground,
                    content = content)
            }
        }
    }

    private fun showApp(state: FerryUiState) {
        val host = ThemeReviewAppHost(model).also { appHost = it }
        compose.setContent {
            Box(Modifier.fillMaxSize().testTag("theme-review-scene")) {
                FerryApp(model = model, dropTargetVisible = false, pickers = host.pickers,
                    state = state.copy(display = state.display.copy(theme = if (dark.value) ThemeChoice.Dark else ThemeChoice.Light)),
                    onCamera = {})
            }
        }
    }

    private fun bothThemes(review: (String) -> Unit) {
        for (isDark in listOf(false, true)) {
            compose.runOnIdle { dark.value = isDark }
            compose.waitForIdle()
            review(if (isDark) "dark" else "light")
        }
    }

    @Test fun messagesOfflineWarningAndQueuedErrorUseProductionSurfaces() {
        val draft = "Keep this draft while reconnecting."
        model.updateDraft(draft)
        val state = base.copy(
            phase = ConnectionPhase.OFFLINE, statusMessage = "Offline — reconnect to send.",
            draft = draft,
            files = listOf(QueuedFile(1, SelectedContent("content://review/notes", "Harbour notes.txt", "text/plain", 2048),
                error = "Example upload interrupted. Retry when connected.")),
        )
        show {
            Column(Modifier.fillMaxSize()) {
                Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                    MessageRow(incoming, state, model, onDownload = { _, _ -> })
                    MessageRow(outgoing, state, model, onDownload = { _, _ -> })
                    BatchBubble(grouped, state, model, save = { _, _ -> })
                }
                Spacer(Modifier.weight(1f))
                Composer(state, model, onPickPhoto = {}, onPickFile = {}, onCamera = {})
            }
        }
        bothThemes { mode ->
            compose.onNodeWithText("Offline — reconnect to send.").assertIsDisplayed()
            compose.onNodeWithText("Example upload interrupted. Retry when connected.").assertIsDisplayed()
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-messages-queue-$mode.png")
        }
    }

    // Resting navigation captures invoke the real semantics callback without injecting a touch ripple.
    @Test fun navigationSelectionAndDisabledManagementActionsRemainVisible() {
        val state = base.copy(timelines = listOf(base.timeline, TimelineInfo("3".repeat(32), "Travel plans")))
        show { NavigationMenu(state, model, open = false, close = {}) }
        bothThemes { mode ->
            compose.onNodeWithText("Travel plans").assertIsDisplayed()
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-navigation-$mode.png")
            compose.onNodeWithContentDescription("Manage timelines").performSemanticsAction(SemanticsActions.OnClick) { assertTrue(it()) }
            compose.onNodeWithText("Rename timeline").assertIsNotEnabled()
            compose.onNodeWithText("Remove timeline").assertIsNotEnabled()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-navigation-menu-$mode.png")
            compose.onNodeWithText("Add timeline").performSemanticsAction(SemanticsActions.OnClick) { assertTrue(it()) }
        }
    }

    @Test fun appearancePreviewMatchesTheThemeUsedBySettings() {
        val state = base.copy(access = AccessPanel(required = false),
            features = ServerFeatures(senderNames = true, senderPhotos = true))
        show { SettingsScreen(state, model, onPickPhoto = {}) }
        bothThemes { mode ->
            captureSettingsSection("Local profile", "settings-profile", mode, resetToTop = true)
            captureSettingsSection("Appearance", "settings-appearance", mode)
            captureSettingsSection("Appearance preview", "settings-preview", mode)
            compose.onNodeWithText("I’ll bring the map.").assertIsDisplayed()
            captureSettingsSection("Timeline content", "settings-timeline", mode)
            captureSettingsSection("Shared access password", "settings-access", mode)
        }
    }

    private fun captureSettingsSection(label: String, scene: String, mode: String, resetToTop: Boolean = false) {
        // performScrollTo only makes a label visible; two adjacent sections can remain in the same
        // viewport. Align the requested section using the production scroll container's semantics.
        val scroll = compose.onNode(hasScrollAction() and hasAnyDescendant(hasText("Local profile")))
        val target = compose.onNodeWithText(label, substring = false)
        if (resetToTop) {
            val position = scroll.fetchSemanticsNode().config[SemanticsProperties.VerticalScrollAxisRange].value()
            scroll.performSemanticsAction(SemanticsActions.ScrollBy) { it(0f, -position) }
        } else {
            target.performScrollTo()
            val delta = target.fetchSemanticsNode().boundsInRoot.top - scroll.fetchSemanticsNode().boundsInRoot.top
            scroll.performSemanticsAction(SemanticsActions.ScrollBy) { it(0f, delta) }
        }
        target.assertIsDisplayed()
        compose.onNode(isDialog()).saveUiScreenshot("android-theme-$scene-$mode.png")
    }

    @Test fun settingsChoicesAndDisabledControlsUseProductionMenus() {
        val choice = mutableStateOf(ThemeChoice.Light)
        show {
            Column(Modifier.fillMaxWidth().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                SettingsChoice("Theme", choice.value, ThemeChoice.entries) { choice.value = it }
                SettingsChoice("Unavailable", "No access", listOf("No access"), enabled = false) {}
            }
        }
        bothThemes { mode ->
            compose.runOnIdle { choice.value = ThemeChoice.Light }
            compose.onNodeWithText("No access").assertIsNotEnabled()
            compose.onNodeWithText("Light").performClick()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-settings-choice-menu-$mode.png")
            compose.onNodeWithText("System").performClick()
        }
    }

    @Test fun messageActionsAndDeleteConfirmationUseTheCurrentTheme() {
        show {
            Column(Modifier.fillMaxWidth().padding(16.dp)) {
                MessageRow(incoming, base, model, onDownload = { _, _ -> })
            }
        }
        bothThemes { mode ->
            compose.onNodeWithText(incoming.text).performTouchInput { longClick() }
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-message-menu-$mode.png")
            compose.onNodeWithText("Delete").performClick()
            compose.onNodeWithText("Delete this message?").assertIsDisplayed()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-delete-dialog-$mode.png")
            compose.onNodeWithText("Cancel").performClick()
        }
    }

    @Test fun customTokenDialogAndItsScopeSelectorUseTheCurrentTheme() {
        // The review is synthetic and never creates a token or supplies a secret.
        val manager = TokenManager(loading = false, action = TokenAction.Create)
        show { TokenDialog(manager, base, model) }
        bothThemes { mode ->
            compose.onNodeWithText("Read only").assertIsDisplayed()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-token-dialog-$mode.png")
            compose.onNodeWithText("Read only").performClick()
            compose.onNodeWithText("Read and write").assertIsDisplayed()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-token-scope-menu-$mode.png")
            compose.onNodeWithText("Read and write").performClick()
            compose.onNodeWithText("Read and write").assertIsDisplayed().performClick()
            compose.onNodeWithText("Read only").performClick()
        }
    }

    @Test fun exportOptionsKeepTheirRadioSemanticsAndDisabledConfirmation() {
        show { ExportDialog(ExportPanel(tree = null), model, chooseFolder = {}, chooseZip = {}) }
        bothThemes { mode ->
            compose.onNodeWithText("One file at a time: a folder you choose; can resume later.").assertIsSelected()
            compose.onNodeWithText("Export").assertIsNotEnabled()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-export-options-$mode.png")
        }
    }


    @Test fun compactTimelineAndItsMenusUseTheRealAppShell() {
        showApp(base.copy(timelines = listOf(base.timeline, TimelineInfo("3".repeat(32), "Travel plans"))))
        bothThemes { mode ->
            compose.onNodeWithContentDescription("Open menu").assertIsDisplayed()
            compose.onNodeWithText(incoming.text).assertIsDisplayed()
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-timeline-$mode.png")
            compose.onNodeWithContentDescription("More options").performSemanticsAction(SemanticsActions.OnClick) { assertTrue(it()) }
            compose.onNodeWithText("Select messages").assertIsEnabled()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-timeline-more-menu-$mode.png")
            compose.onNodeWithText("Select messages").performSemanticsAction(SemanticsActions.OnClick) { assertTrue(it()) }
            compose.onNodeWithContentDescription("Open menu").performSemanticsAction(SemanticsActions.OnClick) { assertTrue(it()) }
            compose.onNodeWithText("Travel plans").assertIsDisplayed()
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-timeline-drawer-$mode.png")
            compose.onNodeWithText("Settings").performSemanticsAction(SemanticsActions.OnClick) { assertTrue(it()) }
            compose.onNodeWithContentDescription("More options").assertIsDisplayed()
        }
    }

    @Test fun emptyTimelineStillOffersItsRealNavigationAndComposer() {
        showApp(base.copy(messages = emptyList()))
        bothThemes { mode ->
            compose.onNodeWithText("Ready to ferry").assertIsDisplayed()
            compose.onNodeWithContentDescription("Send").assertIsNotEnabled()
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-timeline-empty-$mode.png")
        }
    }

    @Test fun composerRestingFocusAndNativeMenusShareTheSameEditor() {
        val draft = "Ready for the next crossing."
        model.updateDraft(draft)
        val state = base.copy(draft = draft)
        lateinit var view: View
        show {
            view = LocalView.current
            Column(Modifier.fillMaxSize()) {
                Spacer(Modifier.weight(1f))
                Composer(state, model, onPickPhoto = {}, onPickFile = {}, onCamera = {})
            }
        }
        val editor = compose.runOnIdle { requireNotNull(findEditor(view)) }
        bothThemes { mode ->
            compose.runOnIdle { editor.clearFocus() }
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-composer-resting-$mode.png")
            compose.onNodeWithContentDescription("Add attachments").performClick()
            compose.onNodeWithText("Photos").assertIsDisplayed()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-composer-attachments-menu-$mode.png")
            compose.onNodeWithText("Files").performClick()
            compose.onNodeWithContentDescription("Message expiry").performClick()
            compose.onNodeWithText("Don't expire").assertIsDisplayed()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-composer-expiry-menu-$mode.png")
            compose.onNodeWithText("Don't expire").performClick()
            compose.runOnIdle { assertTrue(editor.requestFocus()) }
            compose.waitForIdle()
            compose.runOnIdle {
                assertTrue("The native editor must retain focus", editor.hasFocus())
                assertTrue("The synthetic draft must remain intact", editor.text.toString() == draft)
            }
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-composer-focused-$mode.png")
        }
    }

    // Robolectric #8460: platform-width Dialog + TextField can oscillate above the default 320dp.
    // Keep the production dialog untouched; both comparison revisions use the same viewport.
    @Config(qualifiers = "w320dp-h1000dp-mdpi")
    @Test fun messageEditingAndConflictKeepDraftAndRecoveryActionsVisible() {
        val latest = mutableStateOf(outgoing)
        val draft = "I’ll bring a second map and the picnic."
        show { EditMessageDialog(MessageEdit(outgoing.id, 0, draft), latest.value, true, null, model) }
        bothThemes { mode ->
            compose.runOnIdle { latest.value = outgoing }
            compose.onNodeWithText("Edit message").assertIsDisplayed()
            compose.onNodeWithText("Save").assertIsEnabled()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-edit-dialog-$mode.png")
            compose.runOnIdle { latest.value = outgoing.copy(text = "The crossing now leaves at one.", editSequence = 1) }
            compose.onNodeWithText("Use latest version as base").assertIsDisplayed()
            compose.onNodeWithText("Save").assertIsNotEnabled()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-edit-conflict-$mode.png")
        }
    }

    // Robolectric #8460: platform-width Dialog + TextField can oscillate above the default 320dp.
    // Keep the production dialog untouched; both comparison revisions use the same viewport.
    @Config(qualifiers = "w320dp-h1000dp-mdpi")
    @Test fun timelineAddAndDestructiveConfirmationUseProductionForms() {
        val timeline = TimelineInfo("3".repeat(32), "Travel plans")
        val editor = mutableStateOf(TimelineEditor(TimelineEdit.Add))
        show { TimelineEditorDialog(editor.value, base.copy(timeline = timeline), model) }
        bothThemes { mode ->
            compose.runOnIdle { editor.value = TimelineEditor(TimelineEdit.Add) }
            compose.onNodeWithText("New timeline name").assertIsDisplayed()
            compose.onNodeWithText("Add and open").assertIsNotEnabled()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-timeline-add-dialog-$mode.png")
            compose.runOnIdle {
                editor.value = TimelineEditor(TimelineEdit.Remove,
                    detail = TimelineDetail(timeline.id, timeline.name, "a".repeat(32), 12, false))
            }
            compose.onNodeWithText("Permanently remove timeline").assertIsDisplayed()
            compose.onNodeWithText("Remove timeline").assertIsNotEnabled()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-timeline-remove-dialog-$mode.png")
        }
    }

    // Robolectric #8460: platform-width Dialog + TextField can oscillate above the default 320dp.
    // Keep the production dialog untouched; both comparison revisions use the same viewport.
    @Config(qualifiers = "w320dp-h1000dp-mdpi")
    @Test fun tagsAndTheColorEditorUseProductionScreens() {
        val panel = mutableStateOf(TagsPanel())
        show { TagsScreen(base.copy(tagsPanel = panel.value), model) }
        bothThemes { mode ->
            compose.runOnIdle { panel.value = TagsPanel() }
            compose.onNodeWithText("Travel").assertIsDisplayed()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-tags-$mode.png")
            compose.runOnIdle { panel.value = TagsPanel(editor = TagEditor(null, "initial", TagDraft("Harbour", TagColor.CORAL))) }
            compose.onNodeWithText("Share with all timelines").assertIsDisplayed()
            compose.onNode(isDialog() and hasAnyDescendant(hasText("Share with all timelines")))
                .saveUiScreenshot("android-theme-tag-editor-$mode.png")
        }
    }

    @Test fun devicesAndRevokeConfirmationRemainSeparateFromTheirContext() {
        val other = FerryDevice("review-browser", "Review browser", DeviceKind.BROWSER, "2026-12-10T12:00:00Z")
        val panel = mutableStateOf(DevicesPanel(base.serverAddress, devices = listOf(requireNotNull(base.currentDevice), other)))
        show { DevicesScreen(base.copy(devices = panel.value), model) }
        bothThemes { mode ->
            compose.runOnIdle { panel.value = panel.value.copy(confirm = null) }
            compose.onNodeWithText("Connect another device").assertIsDisplayed()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-devices-$mode.png")
            compose.runOnIdle { panel.value = panel.value.copy(confirm = other) }
            compose.onNodeWithText("Revoke “Review browser”?").assertIsDisplayed()
            compose.onNode(isDialog() and hasAnyDescendant(hasText("Revoke “Review browser”?")))
                .saveUiScreenshot("android-theme-device-revoke-dialog-$mode.png")
        }
    }

    @Test fun searchResultsAndTypeAndTagMenusUseProductionViews() {
        val panel = ChatSearch(query = SearchQuery("ferry"), hits = listOf(incoming), searched = true)
        show { SearchDialog(panel, base, model, save = { _, _ -> }) }
        bothThemes { mode ->
            compose.onNodeWithText("Go to message").assertIsDisplayed()
            compose.onNode(isDialog()).saveUiScreenshot("android-theme-search-results-$mode.png")
            compose.onNodeWithContentDescription("Filter by content type").performClick()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-search-types-menu-$mode.png")
            compose.onNodeWithText("All", substring = false).performClick()
            compose.onNodeWithText("Tag: Any tag").performClick()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-search-tags-menu-$mode.png")
            compose.onNodeWithText("Any tag", substring = false).performClick()
        }
    }

    @Test fun selectionToolbarAndItsActionsKeepTheirNativeDisabledState() {
        val state = base.copy(bulkRecall = BulkRecall(setOf(incoming.id)))
        show {
            Column(Modifier.fillMaxSize()) {
                Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) { SelectionToolbar(state, model) }
                MessageRow(incoming, state, model, onDownload = { _, _ -> })
                MessageRow(outgoing, state, model, onDownload = { _, _ -> })
            }
        }
        bothThemes { mode ->
            compose.onNodeWithText("1 selected").assertIsDisplayed()
            compose.onNodeWithTag("theme-review-scene").saveUiScreenshot("android-theme-selection-$mode.png")
            compose.onNodeWithContentDescription("Selected message actions").performClick()
            compose.onNodeWithText("Copy").assertIsEnabled()
            compose.onNode(isPopup()).saveUiScreenshot("android-theme-selection-actions-menu-$mode.png")
            compose.onNodeWithText("Copy").performClick()
        }
    }

    private fun findEditor(view: View): EditText? {
        if (view is EditText) return view
        if (view is ViewGroup) for (i in 0 until view.childCount) findEditor(view.getChildAt(i))?.let { return it }
        return null
    }
}

/** Registers production picker contracts before STARTED; UI is hosted by the Compose test rule. */
internal class ThemeReviewAppHost(model: FerryViewModel) : AutoCloseable {
    private val activity = Robolectric.buildActivity(ComponentActivity::class.java).create()
    val pickers = FerryPickers(activity.get(), model)
    override fun close() { activity.destroy() }
}
