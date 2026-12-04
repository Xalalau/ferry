package com.max1874.ferry

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import org.json.JSONObject
import java.util.Base64

enum class ThemeChoice { System, Light, Dark }
enum class MessageSize(val sp: Int) { Small(14), Standard(16), Large(20) }
enum class Spacing(val gap: Int) { Comfortable(20), Compact(8) }
enum class PasteChoice { Ask, Queue }
enum class StorageStyle(val label: String) { Ring("Ring (default)"), Line("Continuous line"), Segments("Segments") }

data class DisplayOptions(
    val alias: String = "", val photo: String? = null, val theme: ThemeChoice = ThemeChoice.System,
    val size: MessageSize = MessageSize.Standard, val spacing: Spacing = Spacing.Comfortable,
    val automaticImages: Boolean = true,
    val linkCards: Boolean = true, val groupFiles: Boolean = true, val offerTextFile: Boolean = true,
    val paste: PasteChoice = PasteChoice.Ask,
    val automaticYouTubeThumbnails: Boolean = false,
    val showStorageIndicator: Boolean = true, val storageStyle: StorageStyle = StorageStyle.Ring,
    val playBar: Boolean = true,
    // Settings > Timeline features: each hides a feature on this device only; the server's state is never changed.
    val favorites: Boolean = true, val tags: Boolean = true, val inlineMedia: Boolean = true, val compactMedia: Boolean = true,
    val expiringMessages: Boolean = true, val autoCleanup: Boolean = true,
    /** Seconds a new message lives by default; 0 = Don't expire. */
    val defaultExpiry: Long = 0,
    /** Read from the current server; never encoded in this device’s preferences. */
    val serverLinkPreviews: Boolean = false,
) {
    fun encode(): String = JSONObject().put("alias", alias).put("photo", photo).put("theme", theme.name)
        .put("size", size.name).put("spacing", spacing.name)
        .put("autoImages", automaticImages).put("cards", linkCards).put("group", groupFiles)
        .put("offerTextFile", offerTextFile).put("paste", paste.name)
        .put("autoYouTubeThumbnails", automaticYouTubeThumbnails)
        .put("showStorageIndicator", showStorageIndicator).put("storageStyle", storageStyle.name).put("playBar", playBar)
        .put("favorites", favorites).put("tags", tags).put("inlineMedia", inlineMedia).put("compactMedia", compactMedia)
        .put("expiringMessages", expiringMessages).put("autoCleanup", autoCleanup)
        .put("defaultExpiry", defaultExpiry).toString()

    companion object {
        private inline fun <reified T : Enum<T>> JSONObject.option(key: String, default: T): T =
            enumValues<T>().find { it.name == optString(key) } ?: default
        fun decode(encoded: String): DisplayOptions = JSONObject(encoded).run {
            DisplayOptions(optString("alias").take(64), optString("photo").takeIf { it.length in 1..MAX_PHOTO_ENCODING },
                option("theme", ThemeChoice.System), option("size", MessageSize.Standard), option("spacing", Spacing.Comfortable),
                optBoolean("autoImages", true), optBoolean("cards", true), optBoolean("group", true),
                optBoolean("offerTextFile", true), option("paste", PasteChoice.Ask),
                automaticYouTubeThumbnails = optBoolean("autoYouTubeThumbnails", false),
                showStorageIndicator = optBoolean("showStorageIndicator", true), storageStyle = option("storageStyle", StorageStyle.Ring),
                playBar = optBoolean("playBar", true),
                // Settings saved before these switches read as on.
                favorites = optBoolean("favorites", true), tags = optBoolean("tags", true), inlineMedia = optBoolean("inlineMedia", true),
                compactMedia = optBoolean("compactMedia", true), expiringMessages = optBoolean("expiringMessages", true),
                autoCleanup = optBoolean("autoCleanup", true),
                defaultExpiry = (opt("defaultExpiry") as? Number)?.toLong()?.takeIf { Durations.valid(it) } ?: 0L)
        }
    }
}

// ---- What the Timeline features switches leave visible on this device ----------------------------

/** Star actions, star marks and the Favorites screen: on a server with favorites, while Favorites is on. */
internal val FerryUiState.showsFavorites: Boolean get() = display.favorites && favorites.pollCursor != null

/** The composer's expiry choice: while Expiring messages is on, and never on a server from before paged history,
 * which refuses a send that names an expiry. */
internal val FerryUiState.showsExpiry: Boolean get() = display.expiringMessages && !legacyFeed

/** The tag pills of a message, or the union of a group's members; none while Tags is off. */
internal fun FerryUiState.visibleTags(message: FerryMessage): List<TagInfo> = if (display.tags) tags.of(message, timelineId) else emptyList()
internal fun FerryUiState.visibleTags(members: List<FerryMessage>): List<TagInfo> =
    if (display.tags) tags.union(members, timelineId) else emptyList()

/** The tags the chat's tag filter offers; none while Tags is off, which hides the filter. */
internal val FerryUiState.filterTags: List<TagInfo> get() = if (display.tags) tags.catalog?.availableIn(timelineId).orEmpty() else emptyList()

internal const val MAX_PHOTO_ENCODING = 160_000

internal fun decodeHeaderPhoto(encoded: String): Bitmap? = runCatching {
    require(encoded.length <= MAX_PHOTO_ENCODING)
    val bytes = Base64.getDecoder().decode(encoded)
    val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
    BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
    require(bounds.outWidth in 1..HEADER_PHOTO_SIDE && bounds.outHeight in 1..HEADER_PHOTO_SIDE)
    BitmapFactory.decodeByteArray(bytes, 0, bytes.size)
}.getOrNull()
