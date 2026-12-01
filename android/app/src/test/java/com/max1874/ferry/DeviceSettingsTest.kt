package com.max1874.ferry

import androidx.compose.ui.autofill.ContentDataType
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import java.io.File
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class DeviceSettingsTest {
    @get:Rule val temp = TemporaryFolder()

    @Test fun localVerifierUsesRandomSaltAndAtomicPrivateRecord() {
        val path = temp.newFolder(); val store = FileLockStore(path)
        assertNull(store.read())
        val first = OpeningPassword.create("private 🔑")
        val second = OpeningPassword.create("private 🔑")
        assertNotEquals(first, second); assertFalse(first.contains("private")); assertTrue(OpeningPassword.verify(first, "private 🔑"))
        assertFalse(OpeningPassword.verify(first, "private")); assertThrows(IllegalArgumentException::class.java) { OpeningPassword.verify("", "any") }
        store.replace(first); assertEquals(first, FileLockStore(path).read()); store.replace(second); assertEquals(second, store.read())
        path.listFiles()!!.single().writeText("x".repeat(200)); assertThrows(IllegalArgumentException::class.java) { store.read() }
        store.replace(null); assertNull(FileLockStore(path).read())
    }

    @Test fun aPasswordManagerIsOfferedOnlyTheSharedPasswords() {
        fun field(saved: ContentType?) = SemanticsConfiguration().apply { secretAutofill(saved) }
        // The local password and a token shown once: not autofill data, and no password hint of their own.
        val local = field(null)
        assertEquals(ContentDataType.None, local[SemanticsProperties.ContentDataType]); assertFalse(SemanticsProperties.ContentType in local)
        // The join password on the connect screen, and a new one in Settings: the field keeps its text data type.
        for (shared in listOf(ContentType.Password, ContentType.NewPassword)) {
            val config = field(shared)
            assertEquals(shared, config[SemanticsProperties.ContentType]); assertFalse(SemanticsProperties.ContentDataType in config)
        }
        assertNotEquals(ContentType.Password, ContentType.NewPassword)
    }

    // A whole view tree was excluded once, which also kept the shared password away from every password manager.
    @Test fun noViewTreeIsExcludedFromAutofill() {
        val excluding = File("src/main").walkTopDown().filter { it.extension == "kt" || it.extension == "xml" }
            .filter { file -> file.readText().let { "EXCLUDE_DESCENDANTS" in it || "ExcludeDescendants" in it } }.map { it.name }.toList()
        assertEquals("Keep one field out with secretAutofill(null) instead", emptyList<String>(), excluding)
    }

    @Test fun displayChoicesRoundTripAndMissingOptionsKeepSafeDefaults() {
        val defaults = DisplayOptions.decode("{}")
        assertEquals(DisplayOptions(), defaults); assertTrue(defaults.groupFiles && defaults.offerTextFile); assertEquals(PasteChoice.Ask, defaults.paste)
        assertEquals(Spacing.Comfortable, defaults.spacing); assertEquals(20, defaults.spacing.gap)
        val local = defaults.copy(alias = "My tablet", theme = ThemeChoice.Dark, size = MessageSize.Large,
            spacing = Spacing.Compact, automaticImages = false, linkCards = false, groupFiles = false, offerTextFile = false, paste = PasteChoice.Queue)
        assertEquals(local, DisplayOptions.decode(local.encode()))
        // The retired checklist must neither hide a menu item nor reset unrelated choices.
        assertEquals(local, DisplayOptions.decode(org.json.JSONObject(local.encode()).put("actions", org.json.JSONArray()).toString()))
        assertEquals(PasteChoice.Ask, DisplayOptions.decode("""{"paste":"unknown"}""").paste)
    }

    @Test fun thePlayBarDefaultsOnAndItsOptOutPersists() {
        assertTrue(DisplayOptions.decode("""{"alias":"Tablet"}""").playBar) // settings saved before the option
        val off = DisplayOptions().copy(playBar = false)
        assertEquals(off, DisplayOptions.decode(off.encode())); assertTrue(DisplayOptions.decode(off.copy(playBar = true).encode()).playBar)
    }

    @Test fun timelineFeatureSwitchesDefaultOnAndEachOptOutPersists() {
        // Settings saved before the switches keep their own choices and read every switch as on.
        val legacy = DisplayOptions.decode("""{"alias":"Tablet","playBar":false,"defaultExpiry":3600}""")
        assertTrue(legacy.favorites && legacy.tags && legacy.inlineMedia && legacy.compactMedia && legacy.expiringMessages && legacy.autoCleanup)
        assertFalse(legacy.playBar); assertEquals(3_600L, legacy.defaultExpiry); assertEquals("Tablet", legacy.alias)
        val offs = listOf<(DisplayOptions) -> DisplayOptions>({ it.copy(favorites = false) }, { it.copy(tags = false) },
            { it.copy(inlineMedia = false) }, { it.copy(compactMedia = false) }, { it.copy(expiringMessages = false) }, { it.copy(autoCleanup = false) })
        for (off in offs) {
            val value = off(DisplayOptions())
            assertNotEquals(DisplayOptions(), value); assertEquals(value, DisplayOptions.decode(value.encode()))
        }
        val all = offs.fold(DisplayOptions()) { display, off -> off(display) }
        assertEquals(all, DisplayOptions.decode(all.encode()))
        assertEquals(DisplayOptions(), DisplayOptions.decode(all.copy(favorites = true, tags = true, inlineMedia = true, compactMedia = true,
            expiringMessages = true, autoCleanup = true).encode()))
    }

    @Test fun serverStorageDefaultsOnAndRingAndKeepsItsLocalStyleWhileDisabled() {
        val legacy = DisplayOptions.decode("""{"alias":"Tablet"}""")
        assertTrue(legacy.showStorageIndicator); assertEquals(StorageStyle.Ring, legacy.storageStyle)
        assertEquals(StorageStyle.Ring, DisplayOptions.decode("""{"storageStyle":"obsolete"}""").storageStyle)
        for (style in StorageStyle.entries) {
            val off = legacy.copy(showStorageIndicator = false, storageStyle = style)
            val restored = DisplayOptions.decode(off.encode())
            assertEquals(off, restored)
            assertEquals(style, DisplayOptions.decode(restored.copy(showStorageIndicator = true).encode()).storageStyle)
        }
    }

    @Test fun legacySettingsDefaultYouTubeOnAndPersistOptOutSeparatelyFromLanPreviews() {
        val legacy = DisplayOptions.decode("""{"autoImages":false}""")
        assertTrue(legacy.automaticYouTubeThumbnails); assertFalse(legacy.automaticImages)
        val mixed = legacy.copy(automaticYouTubeThumbnails = false, automaticImages = true)
        assertEquals(mixed, DisplayOptions.decode(mixed.encode()))
    }

    @Test fun groupsCanonicalBatchesOnlyAndExpandedRowsLocateIndividualOriginals() {
        val a = "a".repeat(32); val b = "b".repeat(32)
        fun file(seq: Int, batch: String?) = FerryMessage.File("id$seq", seq.toLong(), "same name", DeviceKind.ANDROID,
            "2026-08-30T10:00:00Z", FerryFile("same.txt", "text/plain", 0, ""), batchId = batch)
        val items = listOf(file(1, a), file(2, null), file(3, b), file(4, a), file(5, null))
        val grouped = timelineEntries(items, true)
        assertEquals(listOf("id2", "batch:$b", "batch:$a", "id5"), grouped.map { it.key })
        assertEquals(listOf(items[0], items[3]), (grouped[2] as TimelineEntry.Batch).members)
        assertEquals(2, grouped.indexOfFirst { it.containsMessage("id4") })
        assertEquals(items, timelineEntries(items, false).map { (it as TimelineEntry.Item).message })
        val previous = timelineEntries(items.drop(1), true)
        assertEquals(listOf("id2", "batch:$b", "batch:$a", "id5"), previous.map { it.key })
        // Prepending older siblings never moves/rekeys an already visible bubble.
        assertEquals(previous.map { it.key }, grouped.map { it.key })
        assertEquals(listOf(items[3]), (previous[2] as TimelineEntry.Batch).members)
    }
}
