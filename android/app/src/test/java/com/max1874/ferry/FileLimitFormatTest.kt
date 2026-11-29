package com.max1874.ferry

import com.max1874.ferry.FileLimitFormat.SizeUnit
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class FileLimitFormatTest {
    private val max = FerryFileLimit.MAX_BYTES

    @Test fun generatedBoundsAreTheSettingRange() {
        assertEquals(60129542144L, max)
        assertEquals(536870912L, FerryFileLimit.DEFAULT_BYTES)
    }

    @Test fun formatUsesTheLargestBinaryUnitWithAtMostTwoDecimals() {
        for ((bytes, text) in listOf(1L to "1 B", 1023L to "1023 B", 1024L to "1 KB", 1500L to "1.46 KB", 1152L to "1.13 KB",
            536870912L to "512 MB", 1610612736L to "1.5 GB", max to "56 GB")) {
            assertEquals(text, FileLimitFormat.formatLimit(bytes))
        }
    }

    @Test fun editableKeepsEveryByteInTheLargestExactUnit() {
        assertEquals("512" to SizeUnit.MB, FileLimitFormat.editable(536870912L))
        assertEquals("1500" to SizeUnit.B, FileLimitFormat.editable(1500L))
        assertEquals("1536" to SizeUnit.MB, FileLimitFormat.editable(1610612736L))
        assertEquals("56" to SizeUnit.GB, FileLimitFormat.editable(max))
        assertEquals("1" to SizeUnit.KB, FileLimitFormat.editable(1024L))
        for (bytes in listOf(1L, 1500L, 536870912L, 1610612736L, max)) {
            val (text, unit) = FileLimitFormat.editable(bytes)
            assertEquals(bytes, FileLimitFormat.parse(text, unit))
        }
    }

    @Test fun parseAcceptsPlainDecimalsInsideTheRangeOnly() {
        assertEquals(536870912L, FileLimitFormat.parse("512", SizeUnit.MB))
        assertEquals(536870912L, FileLimitFormat.parse(" 0.5 ", SizeUnit.GB))
        assertEquals(1500L, FileLimitFormat.parse("1500", SizeUnit.B))
        assertEquals(1536L, FileLimitFormat.parse("1.5", SizeUnit.KB))
        assertEquals(102L, FileLimitFormat.parse("0.1", SizeUnit.KB)) // 102.4 rounds to a whole byte
        assertEquals(1L, FileLimitFormat.parse("1", SizeUnit.B))
        assertEquals(1L, FileLimitFormat.parse("0.5", SizeUnit.B)) // rounds up to the minimum
        assertEquals(max, FileLimitFormat.parse("56", SizeUnit.GB))
        assertEquals(max, FileLimitFormat.parse("60129542144", SizeUnit.B))
        for ((text, unit) in listOf("" to SizeUnit.MB, " " to SizeUnit.MB, "0" to SizeUnit.GB, "0.4" to SizeUnit.B, "-1" to SizeUnit.B,
            "abc" to SizeUnit.KB, "1e3" to SizeUnit.B, "1." to SizeUnit.MB, ".5" to SizeUnit.MB, "1,5" to SizeUnit.MB, "+1" to SizeUnit.B,
            "57" to SizeUnit.GB, "56.01" to SizeUnit.GB, "60129542145" to SizeUnit.B, "99999999999999999999999" to SizeUnit.GB, "١" to SizeUnit.B)) {
            assertNull("$text $unit", FileLimitFormat.parse(text, unit))
        }
    }

    @Test fun logSliderCoversTheWholeRangeInRoundUnits() {
        assertEquals(1L, FileLimitFormat.bytesAt(0.0))
        assertEquals(max, FileLimitFormat.bytesAt(1.0))
        assertEquals(0.0, FileLimitFormat.fractionFor(1), 0.0)
        assertEquals(1.0, FileLimitFormat.fractionFor(max), 0.0)
        var previous = 0L
        for (step in 0..10_000) {
            val bytes = FileLimitFormat.bytesAt(step / 10_000.0)
            assertTrue("monotonic at $step", bytes >= previous)
            assertTrue(bytes in 1..max)
            // Snapped to a whole number of one unit, so the field shows it without decimals.
            val (text, _) = FileLimitFormat.editable(bytes)
            assertTrue(text.toLong() in 1..1024)
            previous = bytes
        }
        assertEquals(536870912L, FileLimitFormat.bytesAt(FileLimitFormat.fractionFor(536870912L)))
        assertEquals(1024L, FileLimitFormat.bytesAt(FileLimitFormat.fractionFor(1500L))) // 1.46 KB snaps to the nearest whole KB
        assertEquals(2048L, FileLimitFormat.bytesAt(FileLimitFormat.fractionFor(1800L)))
    }
}
