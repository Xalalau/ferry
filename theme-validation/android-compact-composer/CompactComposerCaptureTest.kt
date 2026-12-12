package com.max1874.ferry

import android.graphics.BitmapFactory
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.BaseInputConnection
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.width
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.unit.dp
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.File
import java.security.MessageDigest

/** External capture fixture: unchanged production Composer and native EditText on both sources. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], qualifiers = "w1000dp-h1400dp-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class CompactComposerCaptureTest {
    @get:Rule val compose = createComposeRule()
    private val width = mutableStateOf(360.dp)
    private lateinit var host: View
    private val baseline = System.getenv("FERRY_COMPACT_COMPOSER_BASELINE") == "1"
    private val model = FerryViewModel(
        FerryViewModelTest.FakeService(), FerryViewModelTest.MemoryCredentials(),
        FerryViewModelTest.MemorySettings(), FerryViewModelTest.MemoryContentStore(), "Pixel",
    )
    private val fixture = FerryUiState(
        deviceName = "Pixel", phase = ConnectionPhase.CONNECTED, sessionInfoLoaded = true,
        currentDevice = FerryDevice("pixel", "Pixel", DeviceKind.ANDROID, "2026-12-12T12:00:00Z"),
        timelinePage = PagePosition(before = 0),
    )

    private fun show(dark: Boolean, fontScale: Float = 1f) {
        RuntimeEnvironment.setFontScale(fontScale)
        compose.setContent {
            host = LocalView.current
            val draft = model.state.collectAsState().value.draft
            FerryTheme(darkTheme = dark) {
                Box(Modifier.width(width.value).background(MaterialTheme.colorScheme.background).testTag("composer-capture")) {
                    Composer(fixture.copy(draft = draft), model, onPickPhoto = {}, onPickFile = {}, onCamera = {})
                }
            }
        }
        compose.waitForIdle()
        focus(false)
    }

    @Test fun lightComposerStates() = journey(false)
    @Test fun darkComposerStates() = journey(true)

    private fun journey(dark: Boolean) {
        show(dark)
        val original = compose.runOnIdle { editor() }
        assertNarrowResting()
        capture("narrow-idle", dark)
        focus(true)
        assertStacked()
        compose.runOnIdle { assertEquals(5, editor().maxLines); assertEquals(1, editor().minLines) }
        capture("narrow-focused", dark)
        val draft = "A short message.\nKept while the composer is collapsed."
        compose.runOnIdle { editor().setText(draft); editor().setSelection(2, 7) }
        compose.waitForIdle()
        capture("narrow-draft-focused", dark)
        focus(false)
        assertNarrowResting()
        compose.runOnIdle {
            assertSame(original, editor())
            assertEquals(draft, editor().text.toString())
            assertEquals(draft, model.state.value.draft)
            assertEquals(2, editor().selectionStart)
            assertEquals(7, editor().selectionEnd)
        }
        capture("narrow-draft-blurred", dark)
        focus(true)
        assertStacked()
        compose.runOnIdle {
            assertSame(original, editor())
            assertEquals(draft, editor().text.toString())
            assertEquals(2, editor().selectionStart)
            assertEquals(7, editor().selectionEnd)
            assertEquals(5, editor().maxLines)
        }
        capture("narrow-draft-refocused", dark)
        focus(false)
        compose.runOnIdle { width.value = 800.dp; editor().setText("") }
        compose.waitForIdle()
        assertInline()
        compose.runOnIdle { assertEquals(5, editor().maxLines) }
        capture("wide-idle", dark)
        focus(true)
        assertInline()
        compose.runOnIdle { assertSame(original, editor()); assertEquals(5, editor().maxLines) }
        capture("wide-focused", dark)
    }

    @Test fun narrowFallbackAndFocusedResizingPreserveTheNativeEditor() {
        width.value = 800.dp
        show(dark = false, fontScale = 2f)
        focus(true)
        val original = compose.runOnIdle {
            editor().apply {
                setText("A draft with an unfinished word")
                setSelection(2, 7)
                requireNotNull(onCreateInputConnection(EditorInfo())).setComposingRegion(2, 7)
            }
        }
        for (dp in listOf(360, 240, 800)) {
            compose.runOnIdle { width.value = dp.dp }
            if (dp < 800) assertStacked() else assertInline()
            compose.runOnIdle {
                assertSame(original, editor())
                assertTrue(editor().hasFocus())
                assertEquals("A draft with an unfinished word", editor().text.toString())
                assertEquals(2, editor().selectionStart)
                assertEquals(7, editor().selectionEnd)
                assertEquals(2, BaseInputConnection.getComposingSpanStart(editor().text))
                assertEquals(7, BaseInputConnection.getComposingSpanEnd(editor().text))
            }
        }
        compose.runOnIdle { width.value = 240.dp }
        focus(false)
        assertStacked()
        for (label in listOf("Add attachments", "Camera", "Record voice message", "Send")) {
            assertEquals(48f, action(label).width, 1f)
        }
        assertTrue(action("Add attachments").bottom <= action("Camera").top)
    }

    private fun focus(focused: Boolean) {
        compose.runOnIdle {
            if (focused) editor().requestFocus()
            else {
                host.rootView.isFocusableInTouchMode = true
                host.rootView.requestFocus()
                editor().clearFocus()
            }
        }
        compose.waitForIdle()
        compose.runOnIdle { assertEquals(focused, editor().hasFocus()) }
    }

    private fun assertNarrowResting() {
        if (baseline) assertStacked() else assertInline(writing = false)
        compose.runOnIdle {
            val e = editor()
            if (baseline) assertEquals(5, e.maxLines)
            else {
                assertEquals(1, e.maxLines)
                val font = e.paint.fontMetricsInt
                val textHeight = e.height - e.compoundPaddingTop - e.compoundPaddingBottom
                assertTrue("The rendered compact hint and draft must occupy at most one native text row",
                    textHeight <= font.bottom - font.top)
            }
        }
    }

    private fun assertStacked() {
        compose.waitForIdle()
        val input = compose.runOnIdle { editorBounds() }
        val actions = listOf("Add attachments", "Camera", "Record voice message", "Send").map(::action)
        assertTrue("Writing area must remain above all buttons: $input / $actions", actions.all { input.bottom <= it.top })
        assertEquals(width.value.value - 36f, input.width, 1f)
    }

    private fun assertInline(writing: Boolean = true) {
        compose.waitForIdle()
        val input = compose.runOnIdle { editorBounds() }
        val add = action("Add attachments")
        val camera = action("Camera")
        assertTrue(input.left >= add.right && input.right <= camera.left)
        assertTrue(input.bottom > camera.top && input.top < camera.bottom)
        compose.runOnIdle {
            val e = editor()
            if (writing) assertTrue(e.width - e.totalPaddingLeft - e.totalPaddingRight >=
                maxOf(200 * e.resources.displayMetrics.density, 12 * e.textSize))
            else assertTrue(e.width >= 48 * e.resources.displayMetrics.density)
        }
    }

    private fun capture(scene: String, dark: Boolean) {
        val theme = if (dark) "dark" else "light"
        val name = "android-compact-composer-$scene-$theme"
        compose.onNodeWithTag("composer-capture").saveUiScreenshot("$name.png")
        val directory = requireNotNull(uiScreenshotDirectory())
        val png = File(directory, "$name.png")
        if (!baseline && scene == "narrow-draft-blurred") assertNoAdjacentDraftInk(png)
        val buttons = JSONObject()
        listOf("Add attachments", "Camera", "Record voice message", "Send").forEach { buttons.put(it, rect(action(it))) }
        val frame = compose.runOnIdle {
            val e = editor()
            JSONObject().put("scene", scene).put("theme", theme).put("composer_width_dp", width.value.value)
                .put("editor", rect(editorBounds())).put("buttons", buttons).put("focused", e.hasFocus())
                .put("text", e.text.toString()).put("min_lines", e.minLines).put("max_lines", e.maxLines)
                .put("max_height_px", e.maxHeight).put("native_line_height_px", e.lineHeight)
                .put("font_top_px", e.paint.fontMetricsInt.top).put("font_bottom_px", e.paint.fontMetricsInt.bottom)
                .put("padding_top_px", e.compoundPaddingTop).put("padding_bottom_px", e.compoundPaddingBottom)
                .put("selection_start", e.selectionStart).put("selection_end", e.selectionEnd)
                .put("scroll_x_px", e.scrollX).put("scroll_y_px", e.scrollY)
                .put("font_size_px", e.textSize).put("font_scale", e.resources.configuration.fontScale)
                .put("png_sha256", MessageDigest.getInstance("SHA-256").digest(png.readBytes()).joinToString("") { "%02x".format(it) })
        }
        File(directory, "$name-frame.json").writeText(frame.toString(2) + "\n")
    }

    private fun assertNoAdjacentDraftInk(png: File) {
        val capture = compose.onNodeWithTag("composer-capture").fetchSemanticsNode().boundsInRoot
        val region = compose.runOnIdle {
            val e = editor()
            val bounds = editorBounds()
            val line = e.layout.getLineForOffset(e.selectionEnd.coerceIn(0, e.length()))
            val lineBottom = bounds.top - capture.top + e.totalPaddingTop + e.layout.getLineBottom(line) - e.scrollY
            intArrayOf((bounds.left - capture.left).toInt(), lineBottom.toInt(),
                (bounds.right - capture.left).toInt(), (bounds.bottom - capture.top).toInt())
        }
        val bitmap = requireNotNull(BitmapFactory.decodeFile(png.absolutePath))
        try {
            assertTrue("The fixture must inspect the space below the preview row", region[1] < region[3])
            for (y in region[1] until region[3]) {
                val background = bitmap.getPixel(region[0], y)
                for (x in region[0] until region[2]) assertEquals(
                    "Adjacent draft-line ink must not leak below the compact preview at ($x,$y)",
                    background, bitmap.getPixel(x, y))
            }
        } finally { bitmap.recycle() }
    }

    private fun rect(r: Rect) = JSONObject().put("left", r.left).put("top", r.top).put("right", r.right).put("bottom", r.bottom)
    private fun action(label: String) = compose.onNodeWithContentDescription(label).fetchSemanticsNode().boundsInRoot
    private fun editor(): EditText = requireNotNull(findEditor(host))
    private fun findEditor(view: View): EditText? {
        if (view is EditText) return view
        if (view is ViewGroup) for (index in 0 until view.childCount) findEditor(view.getChildAt(index))?.let { return it }
        return null
    }
    private fun editorBounds(): Rect {
        val e = editor()
        val origin = IntArray(2).also(host::getLocationOnScreen)
        val location = IntArray(2).also(e::getLocationOnScreen)
        val left = (location[0] - origin[0]).toFloat()
        val top = (location[1] - origin[1]).toFloat()
        return Rect(left, top, left + e.width, top + e.height)
    }
}
