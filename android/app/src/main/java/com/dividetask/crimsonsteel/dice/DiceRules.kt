package com.dividetask.crimsonsteel.dice

/**
 * Single-Roll mechanics, mirroring docs/common/dice_resolution/dice_resolution_design.md.
 *
 * The rule values come from the server (/api/hello → dice_rules, read from
 * dice_resolution_config.yaml) through [update]. The values below only stand in
 * until the app first reaches a server; nothing is rolled before that.
 */
object DiceConfig {
    @Volatile var DIE_SIZE = 10
    @Volatile var BASE_TN = 8
    @Volatile var MIN_TN = 3
    @Volatile var MAX_TN = 9
    @Volatile var SUCCESS_THRESHOLD = 2
    @Volatile var FUMBLE_THRESHOLD = 2
    @Volatile var CRITICAL_ACE_THRESHOLD = 3
    @Volatile var CRITICAL_SUCCESS_THRESHOLD = 4
    @Volatile var FAILURE_MODIFIER = -1
    @Volatile var CRITICAL_MODIFIER = 2

    /** Take the server's dice rules; a key it leaves out keeps its value. */
    fun update(j: org.json.JSONObject?) {
        j ?: return
        fun int(key: String, current: Int) = if (j.has(key) && !j.isNull(key)) j.optInt(key, current) else current
        DIE_SIZE = int("die_size", DIE_SIZE)
        BASE_TN = int("base_target_number", BASE_TN)
        MIN_TN = int("minimum_target_number", MIN_TN)
        MAX_TN = int("maximum_target_number", MAX_TN)
        SUCCESS_THRESHOLD = int("default_success_threshold", SUCCESS_THRESHOLD)
        FUMBLE_THRESHOLD = int("default_fumble_threshold", FUMBLE_THRESHOLD)
        CRITICAL_ACE_THRESHOLD = int("critical_ace_threshold", CRITICAL_ACE_THRESHOLD)
        CRITICAL_SUCCESS_THRESHOLD = int("critical_success_threshold", CRITICAL_SUCCESS_THRESHOLD)
        FAILURE_MODIFIER = int("failure_modifier", FAILURE_MODIFIER)
        CRITICAL_MODIFIER = int("critical_modifier", CRITICAL_MODIFIER)
    }
}

enum class DieState { FAILURE, NEUTRAL, SUCCESS, CRITICAL }

enum class Outcome(val label: String) {
    SUCCESS("Success"),
    FAILURE("Failure"),
    FUMBLE("Fumble"),
}

object DiceRules {

    /**
     * What each die went through after the first throw, for its badge:
     * '↻' rerolled by Luck, '±' nudged (its final value differs with no
     * reroll), null untouched.
     */
    fun marksOf(initial: List<Int>?, rerolled: List<Int?>?, final: List<Int>): List<Char?> =
        final.indices.map { i ->
            when {
                rerolled?.getOrNull(i) != null -> '\u21bb'
                initial != null && i < initial.size && initial[i] != final[i] -> '\u00b1'
                else -> null
            }
        }

    fun dieState(value: Int, tn: Int): DieState = when {
        value == DiceConfig.DIE_SIZE -> DieState.CRITICAL
        value == 1 -> DieState.FAILURE
        value >= tn -> DieState.SUCCESS
        else -> DieState.NEUTRAL
    }

    fun contribution(value: Int, tn: Int, ace: Int = DiceConfig.CRITICAL_MODIFIER): Int = when (dieState(value, tn)) {
        DieState.CRITICAL -> ace
        DieState.FAILURE -> DiceConfig.FAILURE_MODIFIER
        DieState.SUCCESS -> 1
        DieState.NEUTRAL -> 0
    }

    /** Degree of Individual Success. */
    /** [failureModifier]: what a 1 counts for (0 for a Damage Rider, whose 1s take nothing away). [ace]: what an Ace counts for. */
    fun dois(dice: List<Int>, tn: Int, startingValue: Int, failureModifier: Int = DiceConfig.FAILURE_MODIFIER,
             ace: Int = DiceConfig.CRITICAL_MODIFIER): Int =
        startingValue + dice.sumOf { if (it == 1 && it != DiceConfig.DIE_SIZE) failureModifier else contribution(it, tn, ace) }

    fun outcome(dois: Int, canFumble: Boolean = DiceConfig.FAILURE_MODIFIER != 0,
                fumbleThreshold: Int = DiceConfig.FUMBLE_THRESHOLD): Outcome = when {
        canFumble && dois <= -fumbleThreshold -> Outcome.FUMBLE
        dois >= DiceConfig.SUCCESS_THRESHOLD -> Outcome.SUCCESS
        else -> Outcome.FAILURE
    }

    /**
     * Rerolls (dice_resolution_design.md → Reroll; the server's
     * ActionFlow.apply_rerolls). A Condition's reroll claims its dice first:
     * [condition] "successes" takes every Success, "criticals" every Ace.
     * Luck: a positive reroll rerolls up to [positive] non-Successes, lowest
     * first; a negative reroll up to [negative] Successes, highest first.
     * Each die is rerolled at most once.
     * Returns the final dice and, per position, the new value or null.
     */
    fun applyRerolls(
        dice: List<Int>, tn: Int, positive: Int, negative: Int,
        condition: String? = null,
        roll: () -> Int,
    ): Pair<List<Int>, List<Int?>> {
        val final = dice.toMutableList()
        val rerolled = MutableList<Int?>(dice.size) { null }
        for (i in dice.indices) {
            val taken = when (condition) {
                "successes" -> dice[i] >= tn
                "criticals" -> dice[i] == DiceConfig.DIE_SIZE
                else -> false
            }
            if (taken) {
                val v = roll()
                final[i] = v
                rerolled[i] = v
            }
        }
        fun pick(count: Int, eligible: (Int) -> Boolean, highestFirst: Boolean) {
            if (count <= 0) return
            val idx = dice.indices.filter { eligible(dice[it]) && rerolled[it] == null }
                .sortedWith(compareBy<Int>({ if (highestFirst) -dice[it] else dice[it] }, { it }))
            for (i in idx.take(count)) {
                val v = roll()
                final[i] = v
                rerolled[i] = v
            }
        }
        pick(negative, { it >= tn }, highestFirst = true)
        pick(positive, { it < tn }, highestFirst = false)
        return Pair(final, rerolled)
    }

    // --- Fudging (docs/project/action_flow.md → Fudging) ------------------------

    /**
     * The DM's fudge for a roll (never shown to the player), counting the
     * Starting Value: "success" (at least the Success Threshold), "failure"
     * (between the two thresholds), "crit" (a Critical: the Critical Success
     * and Ace thresholds) or "fumble" (at most minus the Fumble Threshold).
     * Any other value (none, null) leaves the dice alone.
     */
    fun fudgeFits(fudge: String?, dois: Int, crits: Int): Boolean = when (fudge) {
        "success" -> dois >= DiceConfig.SUCCESS_THRESHOLD
        "failure" -> dois in fudgeLow("failure")..fudgeHigh("failure")
        "crit" -> dois >= DiceConfig.CRITICAL_SUCCESS_THRESHOLD && crits >= DiceConfig.CRITICAL_ACE_THRESHOLD
        "fumble" -> dois <= -DiceConfig.FUMBLE_THRESHOLD
        else -> true
    }

    private fun fudgeLow(fudge: String): Int = when (fudge) {
        "success" -> DiceConfig.SUCCESS_THRESHOLD
        "failure" -> -DiceConfig.FUMBLE_THRESHOLD + 1
        "crit" -> DiceConfig.CRITICAL_SUCCESS_THRESHOLD
        else -> Int.MIN_VALUE
    }

    private fun fudgeHigh(fudge: String): Int = when (fudge) {
        "failure" -> DiceConfig.SUCCESS_THRESHOLD - 1
        "fumble" -> -DiceConfig.FUMBLE_THRESHOLD
        else -> Int.MAX_VALUE
    }

    /**
     * The dice as rolled, made to fit [fudge] by changing as few dice as
     * possible, each to a random value of the kind it needs (an Ace, a
     * Success, a plain miss, or a 1). Unchanged when they already fit, or
     * when no change could make them fit. Applied before any Luck reroll.
     */
    fun fudge(dice: List<Int>, tn: Int, startingValue: Int, fudge: String?,
              rnd: kotlin.random.Random = kotlin.random.Random.Default, ace: Int = DiceConfig.CRITICAL_MODIFIER): List<Int> {
        if (fudge !in setOf("success", "failure", "crit", "fumble")) return dice
        val size = DiceConfig.DIE_SIZE
        val contrib = dice.map { contribution(it, tn, ace) }
        if (fudgeFits(fudge, startingValue + contrib.sum(), dice.count { it == size })) return dice
        // What each kind of die counts for, and the faces that give it.
        val faces = mapOf(
            ace to listOf(size),
            1 to (tn until size).toList(),
            0 to (2 until tn).toList(),
            DiceConfig.FAILURE_MODIFIER to listOf(1),
        ).filterValues { it.isNotEmpty() }
        val kinds = faces.keys.toList()
        val lo = fudgeLow(fudge!!)
        val hi = fudgeHigh(fudge)
        val maxK = kinds.max(); val minK = kinds.min()
        val n = dice.size
        for (k in 1..n) {
            for (sub in combinations(n, k).shuffled(rnd)) {
                val inSub = sub.toSet()
                val base = startingValue + dice.indices.filter { it !in inSub }.sumOf { contrib[it] }
                val baseCrits = dice.indices.count { it !in inSub && dice[it] == size }
                if (base + k * maxK < lo || base + k * minK > hi) continue
                val pick = IntArray(k)
                fun go(i: Int, sum: Int, crits: Int): Boolean {
                    if (i == k) return fudgeFits(fudge, base + sum, baseCrits + crits)
                    val rest = k - i - 1
                    for (c in kinds.filter { it != contrib[sub[i]] }.shuffled(rnd)) {
                        val s = sum + c
                        if (base + s + rest * maxK < lo || base + s + rest * minK > hi) continue
                        pick[i] = c
                        if (go(i + 1, s, crits + if (c == ace) 1 else 0)) return true
                    }
                    return false
                }
                if (go(0, 0, 0)) {
                    val out = dice.toMutableList()
                    sub.forEachIndexed { i, at -> out[at] = faces.getValue(pick[i]).random(rnd) }
                    return out
                }
            }
        }
        return dice
    }

    /** Every way to choose [k] of [n] positions. */
    private fun combinations(n: Int, k: Int): List<List<Int>> {
        val out = mutableListOf<List<Int>>()
        val cur = ArrayList<Int>(k)
        fun rec(start: Int) {
            if (cur.size == k) { out += cur.toList(); return }
            for (i in start until n) {
                if (n - i < k - cur.size) break
                cur += i; rec(i + 1); cur.removeAt(cur.size - 1)
            }
        }
        rec(0)
        return out
    }
}
