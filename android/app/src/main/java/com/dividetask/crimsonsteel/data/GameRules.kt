package com.dividetask.crimsonsteel.data

import org.json.JSONObject

/** Rule values the screens show, filled from /api/hello's "rules" (the server's config YAMLs). */
object GameRules {
    @Volatile var mainActionsPerTurn = 2
    @Volatile var restWakeHour = 8
    @Volatile var deityChannelDivinityLevel = 4

    fun update(j: JSONObject?) {
        j ?: return
        mainActionsPerTurn = j.optInt("main_actions_per_turn", mainActionsPerTurn)
        restWakeHour = j.optInt("rest_wake_hour", restWakeHour)
        deityChannelDivinityLevel = j.optInt("deity_channel_divinity_level", deityChannelDivinityLevel)
    }

    fun restWakeText(): String {
        val h = restWakeHour % 24
        return "${if (h % 12 == 0) 12 else h % 12} ${if (h < 12) "AM" else "PM"}"
    }
}
