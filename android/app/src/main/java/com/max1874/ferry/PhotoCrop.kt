package com.max1874.ferry

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.util.Base64
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * How the profile photo editor frames its source, as on the Web (photo-crop.js): the centre of the saved square in
 * source pixels, a zoom of 100–300 % and an angle of −180…180° (clockwise on screen).
 */
internal data class PhotoFrame(val cx: Double, val cy: Double, val zoom: Double = 1.0, val degrees: Double = 0.0)

/**
 * The editor's geometry for an upright [width]×[height] source. The saved square is turned by the angle; along either
 * source axis it spans side·(|cos|+|sin|), and at 100 % that span covers the shorter source side. The centre is clamped
 * so the span stays inside the source: the square, and so the round avatar inside it, never shows empty area.
 */
internal class PhotoCrop(val width: Int, val height: Int) {
    init { require(width > 0 && height > 0) { "Unsupported photo dimensions." } }

    fun centered() = PhotoFrame(width / 2.0, height / 2.0)

    /** The saved square's side in source pixels. */
    fun side(frame: PhotoFrame): Double {
        val radians = frame.degrees * PI / 180
        return min(width, height) / (frame.zoom * (abs(cos(radians)) + abs(sin(radians))))
    }

    fun clamped(frame: PhotoFrame): PhotoFrame {
        val zoom = frame.zoom.coerceIn(MIN_ZOOM, MAX_ZOOM)
        val reach = min(width, height) / (2 * zoom) // half the span along each source axis, whatever the angle
        return PhotoFrame(frame.cx.coerceIn(reach, width - reach), frame.cy.coerceIn(reach, height - reach),
            zoom, frame.degrees.coerceIn(-180.0, 180.0))
    }

    /** Move the photo by ([dx], [dy]) on screen, where [view] screen pixels show the saved square's side. */
    fun panned(frame: PhotoFrame, dx: Double, dy: Double, view: Double): PhotoFrame {
        val radians = frame.degrees * PI / 180
        val perPixel = side(frame) / view
        val cos = cos(radians); val sin = sin(radians)
        return clamped(frame.copy(cx = frame.cx - (cos * dx + sin * dy) * perPixel, cy = frame.cy - (-sin * dx + cos * dy) * perPixel))
    }

    fun zoomed(frame: PhotoFrame, zoom: Double) = clamped(frame.copy(zoom = zoom))
    fun turned(frame: PhotoFrame, degrees: Double) = clamped(frame.copy(degrees = degrees))

    /** The Web's ↻ 90° button: a quarter turn clockwise, wrapped into −180…180°. */
    fun rotatedClockwise(frame: PhotoFrame): PhotoFrame {
        val next = frame.degrees + 90
        return turned(frame, if (next > 180) next - 360 else next)
    }

    /** The saved square's corners in source pixels: its top-left, top-right, bottom-right and bottom-left as shown. */
    fun corners(frame: PhotoFrame): List<Pair<Double, Double>> {
        val radians = frame.degrees * PI / 180
        val cos = cos(radians); val sin = sin(radians); val half = side(frame) / 2
        return listOf(-half to -half, half to -half, half to half, -half to half).map { (x, y) ->
            frame.cx + cos * x + sin * y to frame.cy - sin * x + cos * y
        }
    }

    companion object {
        const val MIN_ZOOM = 1.0
        const val MAX_ZOOM = 3.0
    }
}

/** A decoded photo waiting in the editor, and why its last Save failed. Lock, leaving Settings or Cancel drop it. */
data class PhotoDraft(val image: Bitmap, val error: String? = null)

/** The stored photo's side: the bound [decodeHeaderPhoto] accepts. */
internal const val HEADER_PHOTO_SIDE = 144

/** Longest side of the editor's working copy. Even at 300 % it holds more pixels than the saved square. */
private const val EDITOR_MAX_SIDE = 1024

/**
 * Decode a chosen photo for the editor: at most 8 MiB, upright (EXIF applied) and subsampled so a 50 MP photo
 * is never decoded at full size. Never retain the provider URL, original bytes, animation or metadata.
 */
internal fun headerPhotoSource(input: InputStream): Bitmap {
    val out = ByteArrayOutputStream(); val buffer = ByteArray(8192)
    while (true) {
        val n = input.read(buffer); if (n < 0) break
        require(out.size() + n <= FerryFile.MAX_INLINE_IMAGE_BYTES) { "Choose a raster photo under 8 MiB." }; out.write(buffer, 0, n)
    }
    val bytes = out.toByteArray(); val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
    requireNotNull(previewSampleSize(options.outWidth, options.outHeight)) { "Unsupported or oversized photo." }
    var sample = 1
    while (maxOf(options.outWidth, options.outHeight) > EDITOR_MAX_SIDE * sample) sample *= 2
    options.inJustDecodeBounds = false; options.inSampleSize = sample
    // The stored PNG has no EXIF, so the editor works on the upright raster.
    val bitmap = oriented(bytes, requireNotNull(BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)) { "Unsupported photo." })
    if (bitmap.width < 1 || bitmap.height < 1) { bitmap.recycle(); throw IllegalArgumentException("Unsupported photo dimensions.") }
    return bitmap
}

/** Render the framed square into the stored photo: a [HEADER_PHOTO_SIDE]-pixel PNG, Base64-encoded. */
internal fun framedHeaderPhoto(source: Bitmap, frame: PhotoFrame): String {
    val crop = PhotoCrop(source.width, source.height); val framed = crop.clamped(frame)
    val side = HEADER_PHOTO_SIDE.toFloat(); val scale = (side / crop.side(framed)).toFloat()
    val bitmap = Bitmap.createBitmap(HEADER_PHOTO_SIDE, HEADER_PHOTO_SIDE, Bitmap.Config.ARGB_8888)
    return try {
        // The Web's canvas order: centre, turn, scale, then draw the source with its chosen centre at the origin.
        Canvas(bitmap).apply {
            translate(side / 2, side / 2); rotate(framed.degrees.toFloat()); scale(scale, scale)
            translate(-framed.cx.toFloat(), -framed.cy.toFloat())
            drawBitmap(source, 0f, 0f, Paint(Paint.FILTER_BITMAP_FLAG or Paint.ANTI_ALIAS_FLAG))
        }
        val out = ByteArrayOutputStream(); check(bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)) { "Could not prepare photo." }
        Base64.getEncoder().encodeToString(out.toByteArray()).also { require(it.length <= MAX_PHOTO_ENCODING) { "Could not prepare photo." } }
    } finally { bitmap.recycle() }
}
