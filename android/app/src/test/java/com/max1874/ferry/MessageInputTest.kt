package com.max1874.ferry

import androidx.core.view.ContentInfoCompat.SOURCE_APP
import androidx.core.view.ContentInfoCompat.SOURCE_AUTOFILL
import androidx.core.view.ContentInfoCompat.SOURCE_CLIPBOARD
import androidx.core.view.ContentInfoCompat.SOURCE_DRAG_AND_DROP
import androidx.core.view.ContentInfoCompat.SOURCE_INPUT_METHOD
import androidx.core.view.ContentInfoCompat.SOURCE_PROCESS_TEXT
import org.junit.Assert.assertEquals
import org.junit.Test

/** Where content handed to the message field goes, per source. */
class MessageInputTest {
    // The keyboard's GIFs and stickers arrive as SOURCE_INPUT_METHOD: taking only the clipboard's left them unattached.
    @Test fun anImageIsAttachedFromPasteTheKeyboardOrAutofill() {
        for (source in listOf(SOURCE_CLIPBOARD, SOURCE_INPUT_METHOD, SOURCE_AUTOFILL)) assertEquals(Received.Attach, received(source, image = true))
    }

    @Test fun onlyPastedTextGoesThroughThePasteRules() {
        assertEquals(Received.Paste, received(SOURCE_CLIPBOARD, image = false))
        // Refused content tells the keyboard to fall back; autofill and a text action edit the field as anywhere else.
        for (source in listOf(SOURCE_INPUT_METHOD, SOURCE_AUTOFILL, SOURCE_PROCESS_TEXT)) assertEquals(Received.Platform, received(source, image = false))
    }

    @Test fun aDropOrAnUnknownSourceIsNeverTakenAsAPaste() {
        for (source in listOf(SOURCE_DRAG_AND_DROP, SOURCE_PROCESS_TEXT, SOURCE_APP, 99)) for (image in listOf(true, false)) {
            assertEquals(Received.Platform, received(source, image))
        }
    }
}
