package com.dividetask.crimsonsteel.net

import com.dividetask.crimsonsteel.data.AppRelease

/** Comparing this app's build with the server's (docs/project/app_updates.md). No Android classes: unit-tested. */
object AppVersions {
    /** The version part of a version name: "v0.036 a (cb86)" → (0, 36). */
    fun parse(v: String?): Pair<Int, Int>? =
        v?.let { Regex("v(\\d+)\\.(\\d+)").find(it) }?.let { Pair(it.groupValues[1].toInt(), it.groupValues[2].toInt()) }

    fun compare(a: Pair<Int, Int>, b: Pair<Int, Int>) = compareValuesBy(a, b, { it.first }, { it.second })

    /** The commit this app was built from: the "(7bca)" in "v0.039 a (7bca)". */
    fun commitOf(versionName: String?): String? =
        versionName?.let { Regex("\\(([0-9a-f]{4,})\\)").find(it)?.groupValues?.get(1) }

    /**
     * The server's build must be installed whenever it is not this build,
     * older or newer, higher number or lower: the phone runs what the
     * server's branch has (docs/project/app_updates.md). The version name the
     * server's APK calls itself decides: it is this app's own only for the
     * same build. A server that does not send it: the commit decides, else
     * the numbers.
     */
    fun needsUpdate(server: AppRelease?,
                    mine: String = runCatching { com.dividetask.crimsonsteel.BuildConfig.VERSION_NAME }.getOrDefault("")): Boolean {
        val theirs = parse(server?.version) ?: return false
        val own = parse(mine) ?: return false
        server?.build?.let { return it != mine }
        val myCommit = commitOf(mine)
        val serverCommit = server?.commit
        if (myCommit != null && serverCommit != null) return !serverCommit.startsWith(myCommit)
        return compare(theirs, own) != 0
    }
}

/**
 * One install at a time. Android installs in the background and closes the
 * app when it is done, so an install started twice installs the same build
 * twice and closes the app twice. An install not finished within [windowMs]
 * is taken to have gone wrong, and Update is offered again.
 */
class InstallGuard(private val windowMs: Long, private val now: () -> Long) {
    private var version: String? = null
    private var session: Int? = null
    private var since = 0L

    @Synchronized fun begin(v: String) { version = v; session = null; since = now() }

    /** The installer session carrying the install, once it exists. */
    @Synchronized fun carriedBy(id: Int) { session = id }

    /**
     * The install is over without installing. With [id], only if that session
     * carries it: the answer of an older session, abandoned for this one,
     * changes nothing. Returns whether the install was ended.
     */
    @Synchronized fun end(id: Int? = null): Boolean {
        if (id != null && id != session) return false
        version = null
        session = null
        return true
    }

    /** The version being installed, or null. */
    @Synchronized fun current(): String? = version?.takeIf { now() - since < windowMs }
}
