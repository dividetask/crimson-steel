package com.dividetask.crimsonsteel.ui

import android.os.Handler
import android.os.Looper
import com.dividetask.crimsonsteel.net.ApiException

/**
 * The DM tablet's answers to Approval Requests (android_app.md → Combat → Approval Request).
 * An answer hides its request at once so the next one shows, and is sent in the background, one
 * at a time, in order. A lost connection resends it until the server answers; a refusal shows the
 * request again. Kept in memory only: after a restart the server asks again for what it still waits on.
 */
object ApprovalOutbox {

    private class Item(val key: String, val call: ((Result<Unit>) -> Unit) -> Unit, val onDone: (Result<Unit>) -> Unit)

    private const val RETRY_MS = 2000L
    private val handler = Handler(Looper.getMainLooper())
    private val queue = ArrayDeque<Item>()
    private val answered = mutableSetOf<String>()
    private var sending = false

    fun answered(key: String) = key in answered

    fun add(key: String, call: ((Result<Unit>) -> Unit) -> Unit, onDone: (Result<Unit>) -> Unit) {
        answered += key
        queue.addLast(Item(key, call, onDone))
        next()
    }

    /** Forget answers the server has acted on: what it no longer lists, and nothing still to send. */
    fun prune(live: Collection<String>) {
        answered.retainAll { it in live || queue.any { q -> q.key == it } }
    }

    private fun next() {
        if (sending) return
        val item = queue.firstOrNull() ?: return
        sending = true
        item.call { r ->
            val e = r.exceptionOrNull()
            if (e != null && e !is ApiException) {
                sending = false
                handler.postDelayed({ next() }, RETRY_MS)
                return@call
            }
            queue.removeFirst()
            sending = false
            if (e != null) answered -= item.key
            item.onDone(r)
            next()
        }
    }
}
