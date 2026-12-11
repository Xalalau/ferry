package com.max1874.ferry

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember

/** Comparison-only wrapper around the upstream app's original private schemes. No production styling is replaced. */
@Composable
internal fun FerryTheme(darkTheme: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    val scheme = remember(darkTheme) {
        val field = Class.forName("com.max1874.ferry.FerryAppKt")
            .getDeclaredField(if (darkTheme) "darkScheme" else "lightScheme")
        field.isAccessible = true
        field.get(null) as ColorScheme
    }
    MaterialTheme(colorScheme = scheme, content = content)
}
