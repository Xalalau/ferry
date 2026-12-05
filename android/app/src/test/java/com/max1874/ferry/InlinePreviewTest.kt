package com.max1874.ferry

import android.graphics.Bitmap
import android.graphics.Color
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode

/** Actual decoder and matrix pixels: android.jar's no-op Bitmap stubs cannot catch this regression. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [28], manifest = Config.NONE)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class InlinePreviewTest {
    @Test fun jpegOrientationChangesDisplayedPixelsButNeverOriginalBytes() {
        val colors = intArrayOf(Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW)
        val source = Bitmap.createBitmap(80, 40, Bitmap.Config.ARGB_8888)
        for (y in 0 until source.height) for (x in 0 until source.width) {
            source.setPixel(x, y, colors[(if (y < 20) 0 else 2) + if (x < 40) 0 else 1])
        }
        val encoded = ByteArrayOutputStream().also { assertTrue(source.compress(Bitmap.CompressFormat.JPEG, 100, it)) }.toByteArray()
        source.recycle()
        val expected = listOf(
            intArrayOf(0, 1, 2, 3), intArrayOf(1, 0, 3, 2), intArrayOf(3, 2, 1, 0), intArrayOf(2, 3, 0, 1),
            intArrayOf(0, 2, 1, 3), intArrayOf(2, 0, 3, 1), intArrayOf(3, 1, 2, 0), intArrayOf(1, 3, 0, 2),
        )
        for (orientation in 1..8) {
            val original = withOrientation(encoded, orientation)
            val unchanged = original.clone()
            val decoded = decodeInlinePreview(original)
            assertNotNull("EXIF orientation $orientation must decode", decoded)
            decoded!!
            assertEquals("width for orientation $orientation", if (orientation >= 5) 40 else 80, decoded.width)
            assertEquals("height for orientation $orientation", if (orientation >= 5) 80 else 40, decoded.height)
            val positions = listOf(1 to 1, 3 to 1, 1 to 3, 3 to 3)
            positions.forEachIndexed { quadrant, (x, y) ->
                val actual = decoded.getPixel(decoded.width * x / 4, decoded.height * y / 4)
                val wanted = colors[expected[orientation - 1][quadrant]]
                for (channel in listOf<(Int) -> Int>(Color::red, Color::green, Color::blue)) {
                    assertTrue("quadrant $quadrant of orientation $orientation has the wrong pixel: $actual",
                        kotlin.math.abs(channel(actual) - channel(wanted)) <= 8)
                }
            }
            assertArrayEquals("Preview must preserve uploaded/downloaded bytes", unchanged, original)
            decoded.recycle()
        }
        val plain = decodeInlinePreview(encoded)!!
        assertEquals(80, plain.width)
        assertEquals(40, plain.height)
        plain.recycle()
    }

    @OptIn(ExperimentalCoroutinesApi::class)
    @Test fun anEvictedGalleryImageCanBeReopenedWithoutAutomaticRefetchChurn() = runTest {
        val source = Bitmap.createBitmap(1600, 1600, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.BLUE) }
        val png = ByteArrayOutputStream().also { assertTrue(source.compress(Bitmap.CompressFormat.PNG, 100, it)) }.toByteArray()
        source.recycle()
        val device = FerryDevice("0123456789abcdef0123456789abcdef", "Pixel", DeviceKind.ANDROID, "2026-08-30T10:00:00Z")
        val service = FerryViewModelTest.FakeService().apply {
            joinResult = { AccessClaim(device, "local-test-token") }
            attachmentResult = { png }
        }
        val model = FerryViewModel(service, FerryViewModelTest.MemoryCredentials(), FerryViewModelTest.MemorySettings(),
            FerryViewModelTest.MemoryContentStore(), "Pixel", this, StandardTestDispatcher(testScheduler))
        model.updateServerAddress("http://10.0.0.2:42817")
        model.connect(); runCurrent()
        fun row(id: Int) = FerryMessage.File("m$id", id.toLong(), "Pixel", DeviceKind.ANDROID, "2026-08-30T10:00:00Z",
            FerryFile("$id.png", "image/png", png.size.toLong(), "/api/v1/files/m$id"))
        try {
            for (id in 1..4) { model.loadImage(row(id)); runCurrent() }
            assertEquals(4, service.attachmentCalls)
            assertNull("The oldest bitmap must leave the bounded cache", model.state.value.images["m1"])
            assertEquals(3, model.state.value.images.values.count { it != null })
            assertTrue(model.state.value.images.values.sumOf { it?.allocationByteCount?.toLong() ?: 0L } <= (32L shl 20))
            // Four large images on screen must not continually evict and automatically reload one another.
            model.loadImage(row(1)); runCurrent()
            assertEquals(4, service.attachmentCalls)
            // Selecting the old image in the gallery is a new explicit request, not a permanent decode failure.
            model.loadImage(row(1), explicitlyRequested = true); runCurrent()
            assertEquals(5, service.attachmentCalls)
            assertNotNull(model.state.value.images["m1"])
            assertTrue(model.state.value.images.values.sumOf { it?.allocationByteCount?.toLong() ?: 0L } <= (32L shl 20))
            model.loadImage(row(2), explicitlyRequested = true); runCurrent()
            // Navigate back to 4: requesting neighbor 3 must not evict the already loaded current image 4.
            val oldGallery = model.retainGalleryImages(listOf("m1"))
            val release = model.retainGalleryImages(listOf("m4", "m3", "m1"))
            oldGallery() // A late disposal must not retire the replacement gallery's window.
            try {
                for (id in listOf(3, 4, 1)) model.loadImage(row(id), explicitlyRequested = true)
                runCurrent()
                for (id in listOf(3, 4, 1)) assertNotNull("Gallery image $id must remain available", model.state.value.images["m$id"])
                // A late automatic preview from behind the gallery must not displace its active window.
                model.loadImage(row(5)); runCurrent()
                for (id in listOf(3, 4, 1)) assertNotNull(model.state.value.images["m$id"])
                assertNull(model.state.value.images["m5"])
                assertTrue(model.state.value.images.values.sumOf { it?.allocationByteCount?.toLong() ?: 0L } <= (32L shl 20))
            } finally { release() }
            model.loadImage(row(5), explicitlyRequested = true); runCurrent()
            assertNotNull("Closing the gallery must release its retained images", model.state.value.images["m5"])
        } finally { model.disconnect() }
    }

    private fun withOrientation(jpeg: ByteArray, orientation: Int): ByteArray {
        // A single TIFF SHORT entry in a JPEG APP1 block; the compressed raster is unchanged.
        val exif = ByteBuffer.allocate(32).order(ByteOrder.BIG_ENDIAN)
            .put(byteArrayOf(69, 120, 105, 102, 0, 0)).putShort(0x4d4d).putShort(42).putInt(8)
            .putShort(1).putShort(0x0112).putShort(3).putInt(1).putShort(orientation.toShort()).putShort(0).putInt(0).array()
        return jpeg.copyOfRange(0, 2) + byteArrayOf(0xff.toByte(), 0xe1.toByte(), 0, 34) + exif + jpeg.copyOfRange(2, jpeg.size)
    }
}
