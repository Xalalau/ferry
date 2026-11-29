package com.max1874.ferry

import android.net.Uri
import android.provider.DocumentsContract
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.unit.dp

/** [zip]: this export is One ZIP rather than the folder export (One file at a time). Chosen per export, never stored.
 * [saved]: the last ZIP published to Downloads, which the panel offers to open. */
data class ExportPanel(val tree: String?, val picker: String? = null, val run: String? = null,
                       val stopping: Boolean = false, val message: String? = null, val zip: Boolean = false,
                       val saved: SavedDownload? = null) {
    val busy: Boolean get() = run != null
}

/** One ZIP of the open timeline: the server's streamed export ZIP, named like the Web's download
 * (Ferry-<archive_id>.zip), for the timeline it was prepared in. */
data class ExportZip(val name: String, val timeline: String, val timelineName: String)

internal const val EXPORT_ZIP_LINE = "One ZIP: a single file with the transcript and originals."
internal const val EXPORT_FOLDER_LINE = "One file at a time: a folder you choose; can resume later."
internal const val EXPORT_ZIP_STALE = "The timeline or export changed. Nothing was downloaded."

@Composable
internal fun ExportDialog(panel: ExportPanel, model: FerryViewModel, chooseFolder: () -> Unit) {
    AlertDialog(onDismissRequest = model::closeExport, title = { Text("Export chat") }, text = {
        Column(Modifier.verticalScroll(rememberScrollState())) {
            Column(Modifier.selectableGroup()) {
                ExportChoice(EXPORT_ZIP_LINE, panel.zip, !panel.busy && panel.picker == null) { model.chooseExportZip(true) }
                ExportChoice(EXPORT_FOLDER_LINE, !panel.zip, !panel.busy && panel.picker == null) { model.chooseExportZip(false) }
            }
            if (!panel.zip) {
                Text("Save $EXPORT_TRANSCRIPT and attachments to a Ferry folder. Keep Ferry open. Export again to update the transcript and save only missing attachments.")
                panel.tree?.let { Text("Parent: ${DocumentsContract.getTreeDocumentId(Uri.parse(it))}") }
                TextButton(enabled = !panel.busy && panel.picker == null, onClick = chooseFolder) { Text(if (panel.tree == null) "Choose folder" else "Change folder") }
            }
            if (panel.busy) LinearProgressIndicator(Modifier.fillMaxWidth().padding(vertical = 4.dp))
            panel.message?.let { Text(it) }
            panel.saved?.takeIf { panel.zip && !panel.busy }?.let { saved -> TextButton({ model.openDownload(saved) }) { Text("Open") } }
        }
    }, confirmButton = {
        if (panel.busy) TextButton(enabled = !panel.stopping, onClick = model::stopExport) { Text("Stop") }
        else TextButton(enabled = (panel.zip || panel.tree != null) && panel.picker == null, onClick = model::exportChat) {
            Text(if (panel.message == null || panel.zip) "Export" else "Export again")
        }
    }, dismissButton = { TextButton(enabled = !panel.busy, onClick = model::closeExport) { Text("Close") } })
}

@Composable
private fun ExportChoice(label: String, selected: Boolean, enabled: Boolean, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().heightIn(min = 48.dp).selectable(selected, enabled = enabled, role = Role.RadioButton, onClick = onClick),
        verticalAlignment = Alignment.CenterVertically) {
        RadioButton(selected, onClick = null, enabled = enabled)
        Text(label, Modifier.padding(start = 12.dp))
    }
}
