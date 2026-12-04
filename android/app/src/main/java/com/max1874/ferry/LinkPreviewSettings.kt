package com.max1874.ferry

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Checkbox
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp

/** Unknown until read from this server. Failures keep the last confirmed value, never invent a successful save. */
data class LinkPreviewPanel(val loaded: Boolean = false, val busy: Boolean = false, val error: String? = null)

/** Server-wide consent is separate from this installation's additional Address only choice. */
@Composable
internal fun LinkPreviewSettings(state: FerryUiState, model: FerryViewModel) {
    val panel = state.linkPreviewSettings
    var confirming by remember(state.currentDevice?.id, state.serverAddress) { mutableStateOf(false) }
    if (confirming) AlertDialog(onDismissRequest = { confirming = false },
        title = { Text("Turn on link previews for this server?") },
        text = { Text("Ferry Server will contact the sites that visible links point to, for links sent from any device on this server. Those sites can see the server’s network address and the requested path and query, and a one-time link, such as a sign-in or password-reset link, may be used up by the preview request. Your original messages stay unchanged.") },
        confirmButton = { TextButton({ confirming = false; model.linkPreviews(true) }) { Text("Turn on for every device") } },
        dismissButton = { TextButton({ confirming = false }) { Text("Cancel") } })
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text("Applies to every device on this server. Off (the default) shows link addresses only.")
        if (state.currentDevice == null) Text("Connect to a server to manage link previews.")
        else {
            val editable = panel.loaded && !panel.busy
            Row(Modifier.fillMaxWidth().heightIn(min = 48.dp)
                .toggleable(state.display.serverLinkPreviews, enabled = editable, role = Role.Checkbox) {
                    if (it) confirming = true else model.linkPreviews(false)
                }, verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Checkbox(state.display.serverLinkPreviews, onCheckedChange = null, enabled = editable)
                Text("Show link previews")
            }
            if (panel.busy) Text("Checking server…")
            panel.error?.let { Text(it, Modifier.semantics { liveRegion = LiveRegionMode.Polite }, color = MaterialTheme.colorScheme.error) }
            if (!panel.loaded && !panel.busy || panel.error != null)
                TextButton({ model.linkPreviews() }, enabled = !panel.busy) { Text("Retry link preview status") }
        }
    }
}
