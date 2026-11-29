package com.max1874.ferry

/** One Save in flight. [token] tells this run apart from an older run with the same key, so a stale callback
 * from a cancelled or replaced download can neither move this bar nor mark the row as saved. */
data class DownloadTransfer(val name: String, val written: Long, val total: Long?, val token: Long) {
    /** Null while the size is unknown (a group ZIP): the bar is indeterminate. */
    val percent: Int? get() = total?.let { downloadStep(written, it).toInt() }
}

sealed interface DownloadOutcome {
    val token: Long
    data class Done(override val token: Long, val name: String, val size: Long, val saved: SavedDownload) : DownloadOutcome
    data class Failed(override val token: Long, val name: String, val reason: String) : DownloadOutcome
}

/** Group ZIP saves share the map with single files; message IDs never start with this. */
internal const val GROUP_DOWNLOAD = "group:"

/** The Export screen's One ZIP, in the same map; at most one runs, and only from the open timeline. */
internal const val EXPORT_DOWNLOAD = "export:zip"

/** A Save waiting for the confirmation's Download or Cancel; nothing has started yet. */
sealed interface DownloadAsk {
    val title: String
    val detail: String

    /** [surface]: the view the row was saved from; Download checks the row is still shown there. */
    data class File(val message: FerryMessage.File, val surface: PreviewSurface) : DownloadAsk {
        override val title get() = "Download file?"
        override val detail get() = "${message.file.name} · ${byteCount(message.file.size)}"
    }

    /** [size]: the members' bytes, which the stored ZIP carries unchanged plus its small headers. */
    data class Group(val request: GroupSave, val size: Long) : DownloadAsk {
        private val files get() = if (request.ids.size == 1) "1 file" else "${request.ids.size} files"
        override val title get() = "Download $files?"
        override val detail get() = "$files as one ZIP · ${byteCount(size)}"
    }

    /** The Export screen's One ZIP. Its size is known only once the server has streamed it. */
    data class Export(val request: ExportZip) : DownloadAsk {
        override val title get() = "Download this timeline as one ZIP?"
        override val detail get() = "${request.name} · the transcript and original files of “${request.timelineName}”"
    }
}

/**
 * In-app download feedback, beside the system notifications: each row's progress ([active], by message ID or
 * [GROUP_DOWNLOAD] + batch), what this session saved ([saved], so a row keeps its "Saved" mark and opens the file),
 * the last result for the banner ([outcome]) and the Save waiting for confirmation ([asking]). Cleared with the
 * timeline, on lock and on disconnect, so a confirmation never outlives the view it was asked in.
 */
data class Downloads(
    val active: Map<String, DownloadTransfer> = emptyMap(),
    val saved: Map<String, SavedDownload> = emptyMap(),
    val outcome: DownloadOutcome? = null,
    val asking: DownloadAsk? = null,
) {
    fun start(key: String, name: String, total: Long?, token: Long) =
        copy(active = active + (key to DownloadTransfer(name, 0, total, token)), outcome = null)

    fun progress(key: String, token: Long, written: Long): Downloads {
        val transfer = active[key]?.takeIf { it.token == token } ?: return this
        return copy(active = active + (key to transfer.copy(written = written)))
    }

    /** [size] null: the bytes written so far (a group ZIP has no size before it ends). */
    fun finish(key: String, token: Long, saved: SavedDownload, size: Long? = null): Downloads {
        val transfer = active[key]?.takeIf { it.token == token } ?: return this
        return copy(active = active - key, saved = this.saved + (key to saved),
            outcome = DownloadOutcome.Done(token, transfer.name, size ?: transfer.written, saved))
    }

    fun fail(key: String, token: Long, reason: String): Downloads {
        val transfer = active[key]?.takeIf { it.token == token } ?: return this
        return copy(active = active - key, outcome = DownloadOutcome.Failed(token, transfer.name, reason))
    }

    /** Cancelled or torn down: the row loses its bar and gains nothing. */
    fun drop(key: String, token: Long): Downloads =
        if (active[key]?.token == token) copy(active = active - key) else this

    fun dismiss(token: Long): Downloads = if (outcome?.token == token) copy(outcome = null) else this

    val banner: DownloadBanner? get() = when {
        active.size == 1 -> active.values.first().let { DownloadBanner("Downloading ${it.name}…",
            it.percent?.let { p -> "$p%" } ?: byteCount(it.written), it.percent, running = true) }
        active.size > 1 -> {
            val values = active.values
            val percent = if (values.any { it.total == null }) null else values.sumOf { it.total!! }.let { total ->
                downloadStep(values.sumOf { it.written.coerceAtMost(it.total!!) }, total).toInt()
            }
            DownloadBanner("Downloading ${active.size} files…", percent?.let { "$it%" }, percent, running = true)
        }
        else -> when (val result = outcome) {
            is DownloadOutcome.Done -> DownloadBanner("Download complete · ${byteCount(result.size)}", result.name, null, running = false)
            is DownloadOutcome.Failed -> DownloadBanner("Download failed", "${result.name}: ${result.reason}", null, running = false, failed = true)
            null -> null
        }
    }
}

/** The compact banner at the top of the chat. [percent] null while running: indeterminate. */
data class DownloadBanner(val title: String, val detail: String?, val percent: Int?, val running: Boolean, val failed: Boolean = false)

/**
 * The composer's upload bar, like the Web's: which file is going out and the bytes of the whole queue.
 * [done] counts the files this send already confirmed; [written] the bytes of the file in flight. [total] null
 * while any queued size is unknown: the bar is indeterminate. [ticket] gates callbacks from a cancelled send.
 */
data class UploadProgress(val ticket: Long, val position: Int, val count: Int, val name: String, val done: Long, val written: Long,
                          val size: Long?, val total: Long?) {
    val percent: Int? get() = total?.let { downloadStep(done + written, it).toInt() }
    val label: String get() = "Sending $position of $count: $name"
    /** Every byte of the file in flight is out: the server may already hold it even if no answer arrives. */
    val bodySent: Boolean get() = size != null && written >= size

    /** The next file of the queue; the previous one is confirmed. */
    fun next(name: String, size: Long?) = copy(position = position + 1, name = name, done = done + (this.size ?: written), written = 0, size = size)
}
