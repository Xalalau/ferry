package com.max1874.ferry

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ScreenProtectionTest {
    private val open = FerryUiState(deviceName = "Android", phase = ConnectionPhase.CONNECTED)
    /** Every surface the old rules treated on their own: the chat, Settings, the connect form and the lock screen. */
    private val surfaces = listOf(
        open,
        open.copy(access = AccessPanel()),
        open.copy(phase = ConnectionPhase.SETUP),
        open.copy(phase = ConnectionPhase.CONNECTING),
        open.copy(phase = ConnectionPhase.OFFLINE),
        open.copy(changingServer = true),
        open.copy(access = AccessPanel(), phase = ConnectionPhase.SETUP),
    )

    @Test fun aSetLocalLockProtectsEverySurface() {
        for (surface in surfaces) {
            assertTrue(protectsScreen(surface.copy(lockConfigured = true)))
            assertTrue(protectsScreen(surface.copy(lockConfigured = true, locked = true)))
        }
    }

    @Test fun withNoLocalLockNothingIsProtectedSettingsAndTheConnectFormIncluded() {
        for (surface in surfaces) assertFalse(protectsScreen(surface))
    }

    @Test fun theScreenStaysProtectedUntilTheLockStateIsKnown() {
        assertTrue(protectsScreen(null))
    }
}
