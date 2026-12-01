package com.max1874.ferry

import android.Manifest
import android.app.DownloadManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.graphics.drawable.Icon
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.util.Log
import android.webkit.MimeTypeMap
import android.widget.Toast

/**
 * Save on Android 10+ writes into the public Downloads collection, and the system shows it like any other
 * download: a progress notification, then one that opens the saved file itself, or the Downloads app when no viewer
 * can be launched from Ferry (always for an `.apk`: see [downloadOpen]).
 *
 * The bytes still travel through the app's own authenticated transfer. `DownloadManager` cannot keep its rules:
 * it would store the device's bearer token in the system download database, it follows redirects (carrying that
 * header to wherever they point), and it cannot enforce the exact declared size or the exact `/api/v1/files/<id>`
 * path the in-app transfer checks. Below Android 10 there is no Downloads collection without a storage
 * permission, so Save keeps the system "Save to" picker there.
 */

/** Where Android 10+ saves files: Downloads/Ferry. */
internal val DOWNLOADS_SUBFOLDER = "${android.os.Environment.DIRECTORY_DOWNLOADS}/Ferry"
interface DownloadHost {
    /** Whether public Downloads can be written without a storage permission (Android 10+). */
    val available: Boolean
    /** A pending, not yet visible Downloads entry for [name]; throws when it cannot be created. */
    fun create(name: String): String
    /** Makes a completely written entry visible to the Downloads app and other apps. */
    fun publish(uri: String)
    /** Whether the system shows this app's notifications; otherwise the app reports completion itself. */
    fun notifies(): Boolean
    /** Whether the notification permission is missing and the system prompt can still be shown (Android 13+). */
    fun requestable(): Boolean
    /** Opens a published entry the way its "Download complete" notification does, saying so when that is the
     * Downloads app. Throws when nothing can be launched. */
    fun open(name: String, uri: String)
    /** [total] null: the size is not known in advance (a group ZIP). */
    fun progress(key: String, name: String, written: Long, total: Long?)
    /** [uri] is the published entry from [create]; tapping the notification opens it. */
    fun finished(key: String, name: String, uri: String)
    fun failed(key: String, name: String, reason: String)
    fun dismiss(key: String)
}

/** Progress updates only when the visible value changes: whole percents, or every MiB when the size is unknown. */
internal fun downloadStep(written: Long, total: Long?): Long =
    if (total == null) written shr 20 else if (total <= 0L) 100L else (written.coerceIn(0L, total) * 100 / total)

/** The type used only to open a saved file; MediaStore keeps deriving its own from the name (see [AndroidDownloadHost.create]). */
internal fun downloadMimeType(name: String, lookup: (String) -> String?): String? {
    val dot = name.lastIndexOf('.')
    if (dot < 0 || dot == name.length - 1) return null
    val extension = name.substring(dot + 1).lowercase()
    if (extension == "apk") return APK_MIME
    return lookup(extension)?.takeIf { it.isNotBlank() }
}

internal const val APK_MIME = "application/vnd.android.package-archive"

/** What tapping "Download complete" (or an in-app Open) does. */
internal sealed interface DownloadOpen {
    /** ACTION_VIEW on the entry with this exact type. */
    data class View(val mimeType: String) : DownloadOpen
    /** Unknown type: ACTION_VIEW with any type, through the system chooser. */
    data object Choose : DownloadOpen
    /** No viewer can be launched from Ferry: the Downloads app, which lists the file. [install]: an APK to install there. */
    data class Downloads(val install: Boolean) : DownloadOpen {
        /** Shown in the app as the Downloads app opens. */
        val notice: String get() = "Opened Downloads: tap the file there to ${if (install) "install" else "open it"}"
    }
}

internal fun downloadOpen(name: String, lookup: (String) -> String?, canOpen: (String) -> Boolean): DownloadOpen {
    val type = downloadMimeType(name, lookup)
    return when {
        // The installer resolves ACTION_VIEW of an APK, then silently refuses it from an app without
        // REQUEST_INSTALL_PACKAGES, which Ferry does not request. The Downloads app can start the install.
        type == APK_MIME -> DownloadOpen.Downloads(install = true)
        type != null -> if (canOpen(type)) DownloadOpen.View(type) else DownloadOpen.Downloads(install = false)
        canOpen(ANY_TYPE) -> DownloadOpen.Choose
        else -> DownloadOpen.Downloads(install = false)
    }
}

/** The "Download complete" text for [open]; null: nothing can be launched, so the notification has no Open. */
internal fun downloadDoneText(open: DownloadOpen?): String = when (open) {
    is DownloadOpen.Downloads -> "Download complete. Open shows it in Downloads: tap it there to ${if (open.install) "install" else "open it"}."
    null -> "Download complete. No app here can open it: find it in your Downloads folder."
    else -> "Download complete"
}

private const val ANY_TYPE = "*/*"

internal enum class DownloadStage { Running, Done, Failed }

/** What each download notification shows. Progress stays quiet; the result alerts once, so it is seen. */
internal data class DownloadNotice(val channel: String, val text: String, val ongoing: Boolean, val opens: Boolean, val actions: List<String>)

internal fun downloadNotice(stage: DownloadStage) = when (stage) {
    DownloadStage.Running -> DownloadNotice(DOWNLOAD_PROGRESS_CHANNEL, "Downloading…", ongoing = true, opens = false, actions = emptyList())
    DownloadStage.Done -> DownloadNotice(DOWNLOAD_RESULT_CHANNEL, "Download complete", ongoing = false, opens = true, actions = listOf("Open"))
    DownloadStage.Failed -> DownloadNotice(DOWNLOAD_RESULT_CHANNEL, "Download failed", ongoing = false, opens = false, actions = emptyList())
}

internal const val DOWNLOAD_PROGRESS_CHANNEL = "downloads"
internal const val DOWNLOAD_RESULT_CHANNEL = "download_results"

internal class AndroidDownloadHost(private val context: Context) : DownloadHost {
    private val manager = context.getSystemService(NotificationManager::class.java)

    init {
        // Progress on a low channel (no sound per update); the result on a default one. A finished download posted to
        // the low channel landed silently in the shade's "Silent" section, where it went unnoticed.
        manager?.createNotificationChannels(listOf(
            NotificationChannel(DOWNLOAD_PROGRESS_CHANNEL, "Downloads in progress", NotificationManager.IMPORTANCE_LOW),
            NotificationChannel(DOWNLOAD_RESULT_CHANNEL, "Completed downloads", NotificationManager.IMPORTANCE_DEFAULT),
        ))
    }

    override val available = Build.VERSION.SDK_INT >= 29

    override fun create(name: String): String {
        // An early exit rather than check(): lint follows it, so the API 29 calls below are verified, not assumed.
        if (Build.VERSION.SDK_INT < 29) throw IllegalStateException("Downloads needs Android 10 or later.")
        val values = ContentValues().apply {
            // No MIME_TYPE: MediaStore then derives it from the name. Given a type whose usual extension differs
            // (text/plain for notes.md), it would append that extension and change the original filename.
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            // Ferry's files gather in their own folder inside Downloads.
            put(MediaStore.Downloads.RELATIVE_PATH, DOWNLOADS_SUBFOLDER)
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = context.contentResolver.insert(MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), values)
        return checkNotNull(uri) { "Downloads is unavailable." }.toString()
    }

    override fun publish(uri: String) {
        check(Build.VERSION.SDK_INT >= 29)
        val values = ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }
        check(context.contentResolver.update(Uri.parse(uri), values, null, null) == 1) { "The file could not be published to Downloads." }
    }

    override fun notifies() = FerryNotices.allowed(context)

    override fun requestable() = Build.VERSION.SDK_INT >= 33 &&
        context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED

    override fun open(name: String, uri: String) {
        val entry = Uri.parse(uri)
        val open = route(name, entry)
        if (open !is DownloadOpen.Downloads) {
            try { context.startActivity(fileIntent(open, entry)); return } catch (_: ActivityNotFoundException) {} // Gone since the check.
        }
        // startActivity, not the visibility-filtered resolveActivity, decides here; a refusal tries the next one.
        val shown = downloadsIntents().any { intent ->
            try { context.startActivity(intent); true } catch (_: ActivityNotFoundException) { false }
        }
        if (!shown) throw IllegalStateException("No app here can show Downloads. Find it in your Downloads folder.")
        Toast.makeText(context, ((open as? DownloadOpen.Downloads) ?: DownloadOpen.Downloads(install = false)).notice, Toast.LENGTH_LONG).show()
    }

    private fun builder(name: String, stage: DownloadStage): Notification.Builder {
        val notice = downloadNotice(stage)
        return Notification.Builder(context, notice.channel).setSmallIcon(R.drawable.ferry_notification)
            .setContentTitle(name).setContentText(notice.text).setVisibility(Notification.VISIBILITY_PRIVATE)
            .setOngoing(notice.ongoing).setAutoCancel(!notice.ongoing)
    }

    /** The system Downloads app, else the Files app at its Downloads root. */
    private fun downloadsIntents() = listOf(
        Intent(DownloadManager.ACTION_VIEW_DOWNLOADS),
        Intent(Intent.ACTION_VIEW).setDataAndType(DocumentsContract.buildRootUri(DOWNLOADS_DOCUMENTS, "downloads"), DocumentsContract.Root.MIME_TYPE_ITEM),
    ).map { it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }

    private fun view(uri: Uri, type: String) = Intent(Intent.ACTION_VIEW).setDataAndType(uri, type)
        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)

    /** The manifest's <queries> makes viewer apps and the Downloads apps visible to these checks on Android 11+. */
    private fun route(name: String, entry: Uri): DownloadOpen = downloadOpen(name, { MimeTypeMap.getSingleton().getMimeTypeFromExtension(it) },
        { type -> view(entry, type).resolveActivity(context.packageManager) != null })

    private fun fileIntent(open: DownloadOpen, entry: Uri): Intent = when (open) {
        is DownloadOpen.View -> view(entry, open.mimeType)
        else -> Intent.createChooser(view(entry, ANY_TYPE), null).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }

    /** What the notification's Open launches, with the route it took; null when nothing can be launched. */
    private fun notificationOpen(name: String, uri: String): Pair<Intent, DownloadOpen>? {
        val entry = Uri.parse(uri)
        return when (val open = route(name, entry)) {
            is DownloadOpen.Downloads -> downloadsIntents().firstOrNull { it.resolveActivity(context.packageManager) != null }?.let { it to open }
            else -> fileIntent(open, entry) to open
        }
    }

    override fun progress(key: String, name: String, written: Long, total: Long?) = post(key, builder(name, DownloadStage.Running)
        .setCategory(Notification.CATEGORY_PROGRESS).setOnlyAlertOnce(true)
        .setProgress(100, if (total == null) 0 else downloadStep(written, total).toInt(), total == null).build())

    override fun finished(key: String, name: String, uri: String) {
        val target = notificationOpen(name, uri)
        val text = downloadDoneText(target?.second)
        val builder = builder(name, DownloadStage.Done).setContentText(text).setStyle(Notification.BigTextStyle().bigText(text))
        // The tap and the explicit "Open" action share one PendingIntent. Without a target there is no Open to fail silently.
        target?.let { (intent, _) ->
            val open = PendingIntent.getActivity(context, key.hashCode(), intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            builder.setContentIntent(open)
            for (label in downloadNotice(DownloadStage.Done).actions) builder.addAction(Notification.Action.Builder(null as Icon?, label, open).build())
        }
        post(key, builder.build())
    }

    override fun failed(key: String, name: String, reason: String) = post(key, builder(name, DownloadStage.Failed)
        .setStyle(Notification.BigTextStyle().bigText("Download failed. $reason")).build())

    override fun dismiss(key: String) { manager?.cancel(key, ID) }

    private fun post(key: String, notification: Notification) {
        if (!FerryNotices.allowed(context)) return
        try {
            manager?.notify(key, ID, notification)
        } catch (error: SecurityException) {
            Log.w(FerryNotices.TAG, "Download notification not posted: ${error.javaClass.simpleName}") // Permission revoked since the check.
        }
    }

    private companion object {
        const val ID = 4 // FerryNotices uses 1–3.
        const val DOWNLOADS_DOCUMENTS = "com.android.providers.downloads.documents"
    }
}
