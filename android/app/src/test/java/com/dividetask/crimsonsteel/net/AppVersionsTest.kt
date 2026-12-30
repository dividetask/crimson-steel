package com.dividetask.crimsonsteel.net

import com.dividetask.crimsonsteel.data.AppRelease
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AppVersionsTest {
    @Test fun readsTheCommitFromTheVersionName() {
        assertEquals("7bca", AppVersions.commitOf("v0.039 a (7bca)"))
        assertEquals(null, AppVersions.commitOf("v0.039 a (unknown)"))
    }

    @Test fun sameBuildIsUpToDate() {
        assertFalse(AppVersions.needsUpdate(AppRelease("v0.039", "e04095d"), "v0.039 a (e040)"))
    }

    @Test fun aServerOnlyCommitsApkIsStillAnUpdate() {
        // v0.040.apk built from 7bcaba1 calls itself v0.039 a (7bca).
        assertTrue(AppVersions.needsUpdate(AppRelease("v0.040", "7bcaba1"), "v0.039 a (e040)"))
        assertFalse(AppVersions.needsUpdate(AppRelease("v0.040", "7bcaba1"), "v0.039 a (7bca)"))
    }

    @Test fun anOlderBuildIsAnUpdateToo() {
        assertTrue(AppVersions.needsUpdate(AppRelease("v0.037", "3471632"), "v0.039 a (e040)"))
    }

    // The tablets of 2026-12-17 ran v0.294 against a server offering v0.101: not forced by the old rule.
    @Test fun aHigherNumberOnTheTabletIsAnUpdateToo() {
        assertTrue(AppVersions.needsUpdate(AppRelease("v0.101", null), "v0.294 a (f948)"))
        assertTrue(AppVersions.needsUpdate(AppRelease("v0.101", null, "v0.101 q (e82be)"), "v0.294 a (f948)"))
    }

    @Test fun theApksOwnVersionNameDecides() {
        // The same build under another file name (v0.100.apk was v0.294 a) is not an update.
        assertFalse(AppVersions.needsUpdate(AppRelease("v0.100", null, "v0.294 a (f948)"), "v0.294 a (f948)"))
        // Same number, another commit or letter: an update, with no commit recorded by the server.
        assertTrue(AppVersions.needsUpdate(AppRelease("v0.103", null, "v0.103 b (9fdb)"), "v0.103 a (21d4b)"))
        assertFalse(AppVersions.needsUpdate(AppRelease("v0.103", "0000000", "v0.103 a (21d4b)"), "v0.103 a (21d4b)"))
    }

    @Test fun withoutCommitsComparesNumbers() {
        assertTrue(AppVersions.needsUpdate(AppRelease("v0.040", null), "v0.039 a (e040)"))
        assertTrue(AppVersions.needsUpdate(AppRelease("v0.038", null), "v0.039 a (e040)"))
        assertFalse(AppVersions.needsUpdate(AppRelease("v0.039", null), "v0.039 a (e040)"))
        assertFalse(AppVersions.needsUpdate(null, "v0.039 a (e040)"))
    }

    // An install started twice installs the same build twice, and closes the app twice.

    @Test fun onlyOneInstallAtATime() {
        var now = 0L
        val guard = InstallGuard(180_000) { now }
        assertEquals(null, guard.current())
        guard.begin("v0.060")
        now = 60_000
        assertEquals("v0.060", guard.current())
    }

    @Test fun anInstallThatNeverFinishesIsOfferedAgain() {
        var now = 0L
        val guard = InstallGuard(180_000) { now }
        guard.begin("v0.060")
        now = 180_000
        assertEquals(null, guard.current())
    }

    @Test fun aFailedOrCancelledInstallIsOfferedAgain() {
        val guard = InstallGuard(180_000) { 0L }
        guard.begin("v0.060")
        guard.carriedBy(7)
        assertTrue(guard.end(7))
        assertEquals(null, guard.current())
        guard.begin("v0.060")
        assertTrue(guard.end())   // the download failed: no session yet
        assertEquals(null, guard.current())
    }

    @Test fun anOlderSessionsAnswerDoesNotEndTheInstall() {
        val guard = InstallGuard(180_000) { 0L }
        guard.begin("v0.060")
        assertFalse(guard.end(3))   // the old session answers before the new one exists
        guard.carriedBy(7)
        assertFalse(guard.end(3))
        assertEquals("v0.060", guard.current())
    }
}
