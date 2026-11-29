package com.max1874.ferry

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.sqrt

class PhotoCropTest {
    private val crop = PhotoCrop(400, 300)

    private fun assertCorners(expected: List<Pair<Double, Double>>, frame: PhotoFrame, of: PhotoCrop = crop) {
        val actual = of.corners(frame)
        expected.zip(actual).forEach { (e, a) ->
            assertEquals(e.first, a.first, 1e-6); assertEquals(e.second, a.second, 1e-6)
        }
    }

    @Test fun atFirstTheSquareCoversTheShorterSideInTheMiddle() {
        val frame = crop.centered()
        assertEquals(PhotoFrame(200.0, 150.0, 1.0, 0.0), frame)
        assertEquals(300.0, crop.side(frame), 1e-9)
        assertCorners(listOf(50.0 to 0.0, 350.0 to 0.0, 350.0 to 300.0, 50.0 to 300.0), frame)
    }

    @Test fun zoomShrinksTheSourceSquareAndStaysWithinRange() {
        assertEquals(150.0, crop.side(crop.zoomed(crop.centered(), 2.0)), 1e-9)
        assertCorners(listOf(125.0 to 75.0, 275.0 to 75.0, 275.0 to 225.0, 125.0 to 225.0), crop.zoomed(crop.centered(), 2.0))
        assertEquals(PhotoCrop.MAX_ZOOM, crop.zoomed(crop.centered(), 5.0).zoom, 0.0)
        assertEquals(PhotoCrop.MIN_ZOOM, crop.zoomed(crop.centered(), 0.5).zoom, 0.0)
    }

    @Test fun draggingMovesThePhotoWithTheFinger() {
        // 100 screen pixels show the 300-pixel square: dragging 10 to the right reveals 30 source pixels on the left.
        val right = crop.panned(crop.centered(), 10.0, 0.0, 100.0)
        assertEquals(170.0, right.cx, 1e-9); assertEquals(150.0, right.cy, 1e-9)
        assertCorners(listOf(20.0 to 0.0, 320.0 to 0.0, 320.0 to 300.0, 20.0 to 300.0), right)
        // Turned a quarter clockwise, the source's +y side is on the screen's left.
        val turned = crop.zoomed(crop.turned(crop.centered(), 90.0), 2.0)
        val moved = crop.panned(turned, 10.0, 0.0, 100.0)
        assertEquals(200.0, moved.cx, 1e-9); assertEquals(165.0, moved.cy, 1e-9)
    }

    @Test fun clampingNeverLetsTheSquareLeaveTheSource() {
        assertEquals(150.0, crop.panned(crop.centered(), 1e6, 0.0, 100.0).cx, 1e-9) // the left edge stops at 0
        assertEquals(150.0, crop.panned(crop.centered(), 0.0, -1e6, 100.0).cy, 1e-9) // no room vertically at 100 %
        for (shape in listOf(PhotoCrop(400, 300), PhotoCrop(300, 900), PhotoCrop(1, 1), PhotoCrop(1024, 17))) {
            for (degrees in -180..180 step 15) for (zoom in listOf(1.0, 1.37, 2.0, 3.0)) {
                for ((dx, dy) in listOf(1e6 to 1e6, -1e6 to 1e6, 1e6 to -1e6, -1e6 to -1e6, 7.0 to -3.0)) {
                    val frame = shape.panned(shape.zoomed(shape.turned(shape.centered(), degrees.toDouble()), zoom), dx, dy, 100.0)
                    // All four corners inside: the convex square, and the circle within it, show no empty area.
                    for ((x, y) in shape.corners(frame)) {
                        assertTrue("$degrees° ${zoom}x ($x, $y)", x >= -1e-6 && x <= shape.width + 1e-6 && y >= -1e-6 && y <= shape.height + 1e-6)
                    }
                }
            }
        }
    }

    @Test fun anyAngleCoversTheShorterSideAtFullZoomOut() {
        val diagonal = crop.turned(crop.centered(), 45.0)
        assertEquals(300.0 / sqrt(2.0), crop.side(diagonal), 1e-9)
        val corners = crop.corners(diagonal)
        assertEquals(0.0, corners.minOf { it.second }, 1e-6); assertEquals(300.0, corners.maxOf { it.second }, 1e-6)
        // A quarter turn swaps which source edge is on top: the shown top-left is the source's bottom-left.
        assertCorners(listOf(50.0 to 300.0, 50.0 to 0.0, 350.0 to 0.0, 350.0 to 300.0), crop.turned(crop.centered(), 90.0))
    }

    @Test fun rotateButtonStepsAQuarterClockwiseLikeTheWeb() {
        val angles = generateSequence(crop.centered()) { crop.rotatedClockwise(it) }.take(6).map { it.degrees }.toList()
        assertEquals(listOf(0.0, 90.0, 180.0, -90.0, 0.0, 90.0), angles)
        assertEquals(-135.0, crop.rotatedClockwise(crop.turned(crop.centered(), 135.0)).degrees, 0.0)
        assertEquals(180.0, crop.turned(crop.centered(), 400.0).degrees, 0.0)
    }
}
