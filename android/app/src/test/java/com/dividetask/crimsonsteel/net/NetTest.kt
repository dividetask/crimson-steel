package com.dividetask.crimsonsteel.net

import com.dividetask.crimsonsteel.data.Initiative
import com.dividetask.crimsonsteel.data.SkillView
import com.dividetask.crimsonsteel.data.Sheet
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NetTest {

    @Test fun parsesDiscoveryReply() {
        val s = ServerLocator.parseReply(
            """{"service":"crimson-steel","version":1,"http_port":4567,"name":"The Shattered Beacon"}""", "192.168.1.10")
        assertEquals(ServerInfo("192.168.1.10", 4567, "The Shattered Beacon"), s)
        assertEquals("http://192.168.1.10:4567", s!!.baseUrl)
    }

    @Test fun ignoresOtherReplies() {
        assertNull(ServerLocator.parseReply("""{"service":"something-else","http_port":80}""", "1.2.3.4"))
        assertNull(ServerLocator.parseReply("not json", "1.2.3.4"))
        assertNull(ServerLocator.parseReply("""{"service":"crimson-steel","http_port":0}""", "1.2.3.4"))
    }

    @Test fun readsDeviceCookieOnly() {
        assertEquals("abc-123", Api.parseDeviceCookie("crimson_device_id=abc-123; path=/; HttpOnly"))
        assertNull(Api.parseDeviceCookie("rack.session=xyz; path=/"))
    }

    @Test fun parsesSheetFromApiJson() {
        val j = JSONObject("""
            {"ok":true,"id":1,"name":"Ash Windmere","player":"Sam","summary":"Human Bard 3","tier":1,
             "vitals":{"hp":{"current":8,"max":14},"temp_hp":0,"mana":{"current":8,"max":13,"regen":3},
                       "toxicity":{"current":3,"threshold":22},"damage_reduction":1,"damage_resilience":1},
             "speed":30,
             "attributes":[{"key":"str","label":"Strength","score":12,
               "check":{"name":"Strength check","dice_count":7,"tn":7,"starting_value":0,"base_tn":8,
                        "bonus_penalty_list":[["Competency",1]],"ranks":0},
               "save":{"name":"Strength save","dice_count":9,"tn":6,"starting_value":0,"base_tn":8,
                        "bonus_penalty_list":[["Competency",1],["Guidance",1]],"ranks":2}}],
             "skills":[{"key":"acrobatics","name":"Acrobatics","attribute":"dex","ranks":0,"dice":10,"bonus":1,
               "trained":false,"roll":null}],
             "abilities":[{"name":"Bardic Spellcasting","description":"..."}]}
        """.trimIndent())
        val s = Sheet.from(j)
        assertEquals("Ash Windmere", s.name)
        assertEquals(22, s.toxicity!!.max)
        assertEquals(6, s.attributes[0].save!!.tn)
        assertEquals(listOf("Competency" to 1, "Guidance" to 1), s.attributes[0].save!!.bonusPenaltyList)
        assertNull(s.skills[0].roll)
        assertTrue(!s.hasMath)   // a server without the math: no "?" on the sheet
    }

    @Test fun parsesSheetMath() {
        val j = JSONObject("""
            {"ok":true,"id":1,"name":"Ash Windmere",
             "vitals":{"hp":{"current":8,"max":14},"combat_pool":16,
               "math":{"hp":{"title":"Hit Points","lines":["Tier 1: 14 CON = 14","14 − 6 damage = 8"]},
                       "combat_pool":{"title":"Combat Pool","lines":["3 martial × 2 + 18 WIS = 24"],
                         "table":{"head":["Dice","Each","Cost","Left"],"rows":[["1–4","free","0","24"]],
                                  "foot":["16 dice","","24","0"]},
                         "note":"Next die costs 4"}}},
             "attributes":[{"key":"str","label":"Strength","score":12,
               "math":{"title":"Strength","lines":["10 base + 1 racial + 1 inherent = 12"]},
               "check_math":{"title":"Strength check","lines":["TN: 8 − 1 = 7"]}}],
             "skills":[{"key":"arcana","name":"Arcana","attribute":"int","ranks":5,"dice":8,"bonus":2,"trained":true,
               "math":{"title":"Arcana","lines":["Bard 3 · Aligned: floor(5 × level ÷ 3) = 5 ranks"]}}]}
        """.trimIndent())
        val s = Sheet.from(j)
        assertTrue(s.hasMath)
        assertEquals(16, s.combatPool)
        assertEquals(listOf("Tier 1: 14 CON = 14", "14 − 6 damage = 8"), s.math["hp"]!!.lines)
        val pool = s.math["combat_pool"]!!
        assertEquals(listOf("Dice", "Each", "Cost", "Left"), pool.table!!.head)
        assertEquals(listOf(listOf("1–4", "free", "0", "24")), pool.table!!.rows)
        assertEquals("Next die costs 4", pool.note)
        assertNull(s.math["hp"]!!.table)
        assertEquals("Strength", s.attributes[0].math!!.title)
        assertEquals("Strength check", s.attributes[0].checkMath!!.title)
        assertNull(s.attributes[0].saveMath)
        assertEquals("Arcana", s.skills[0].math!!.title)
    }

    @Test fun parsesALevelUpStep() {
        val j = JSONObject("""
            {"ok":true,"answers":["bard"],"summary":["Bard 3 → 4","Tier 1 → 2"],
             "question":{"title":"Bard: 1 new Skill","kind":"many","count":1,
               "options":[{"value":"athletics","label":"Athletics","group":"Unaligned"},
                          {"value":"perform_","label":"Perform","group":"Aligned","set":true}]},
             "error":null}
        """.trimIndent())
        val s = com.dividetask.crimsonsteel.data.LevelUpStep.from(j)
        assertEquals(listOf("bard"), s.answers)
        assertEquals(listOf("Bard 3 → 4", "Tier 1 → 2"), s.summary)
        assertEquals("many", s.question!!.kind)
        assertEquals(1, s.question!!.count)
        assertEquals("Aligned", s.question!!.options[1].group)
        assertNull(s.error)
        // Nothing left to ask: the level can be taken.
        val ready = com.dividetask.crimsonsteel.data.LevelUpStep.from(
            JSONObject("""{"ok":true,"answers":["bard","athletics"],"summary":[],"question":null}"""))
        assertNull(ready.question)
        assertEquals(1, Sheet.from(JSONObject("""{"ok":true,"id":1,"levels_to_take":1}""")).levelsToTake)
    }

    @Test fun parsesInitiativeOptions() {
        val j = JSONObject("""
            {"ok":true,"combat_active":true,"round_label":"Round 2","my_turn":true,
             "me":{"combatant_id":4,"pool":{"remaining":12,"max":16},"main_actions_remaining":2,
                   "mana":{"current":8,"max":13}},
             "order":[{"combatant_id":4,"name":"Ash","is_pc":true,"acting":true,"is_you":true,"initiative":"X865"}],
             "options":[
               {"key":"attack:Rapier","label":"Attack: Rapier","kind":"attack","category":"main","detail":"",
                "dice":[{"dice":2,"pool_cost":4,"affordable":true}],"pool_cost":null,"mana_cost":0,"disabled":false},
               {"key":"end_turn","label":"End Turn","kind":"end_turn","category":"free","detail":"","dice":[],
                "pool_cost":0,"mana_cost":0,"disabled":false},
               {"key":"cast:Fire Dart","label":"Cast: Fire Dart","name":"Fire Dart","kind":"cast","tier":0,
                "skill":{"name":"Evocation","dice":7,"bonus":2},"speed":0,"category":"main","detail":"1 mana",
                "dice":[{"dice":4,"pool_cost":4,"affordable":true}],"pool_cost":null,"mana_cost":1,"disabled":false}],
             "requests":[{"id":"ab12","key":"move","label":"Move","category":"main","dice":null,"pool_cost":4,"mana_cost":0}]}
        """.trimIndent())
        val i = Initiative.from(j)
        assertTrue(i.myTurn)
        assertEquals(12, i.pool!!.current)
        assertNull(i.options[0].poolCost)
        assertTrue(i.options[1].isEndTurn)
        assertEquals("Move (pool 4)", i.requests[0].summary)
        val dart = i.options[2]
        assertEquals("Cast Fire Dart", dart.actionText)
        assertEquals(0, dart.tier)
        assertEquals(SkillView("Evocation", 7, 2), dart.skill)
        assertEquals("Attack with Rapier", i.options[0].copy(name = "Rapier").actionText)
    }

    @Test fun parsesAParrysSpeedAndTheTableClears() {
        val j = JSONObject("""
            {"ok":true,"table_clears":3,"news":[],"prompts":[{"flow_id":"f","task_id":"t","kind":"choice","step":"defense",
              "title":"Choose your defense","body":"","status":"waiting",
              "options":[{"value":"dodge|2","label":"2","summary":"Dodge — 2 dice","group":"dodge","group_label":"Dodge",
                          "dice":2,"disabled":false,"speed":0},
                         {"value":"parry:Rapier|2","label":"2","summary":"Parry with Rapier — 2 dice","group":"parry:Rapier",
                          "group_label":"Parry with Rapier","dice":2,"disabled":false,"speed":2}]}]}
        """.trimIndent())
        val p = com.dividetask.crimsonsteel.data.PromptsNews.from(j)
        assertEquals(3, p.tableClears)
        assertEquals(listOf(0, 2), p.prompts[0].options.map { it.speed })
        // An older server sends neither.
        assertNull(com.dividetask.crimsonsteel.data.PromptsNews.from(JSONObject("""{"ok":true}""")).tableClears)
    }

    @Test fun parsesTheHistory() {
        val j = JSONObject("""
            {"ok":true,"actions":[
              {"flow_id":"b2","text":"Orc hit Garroth Vask with Greataxe for 9 slashing damage.","action_line":"Orc Attacks Garroth Vask with Greataxe",
               "round":"Round 2","yours":false,
               "rolls":[{"task_id":"t1","owner":"Orc","name":"Attack","what":"Martial","bonus":1,"dice_count":3,"tn":7,"starting_value":0,
                         "positive_reroll":0,"negative_reroll":0,"status":"approved","summary":"2 successes",
                         "dice":[9,8,2],"rerolled":null,"final":[9,8,2],"successes":2,"color":"#D4D4D8"}]},
              {"flow_id":"a1","text":"Garroth Vask used Rage.","action_line":"You Use Rage","round":null,"yours":true,"rolls":[]}]}
        """.trimIndent())
        val past = com.dividetask.crimsonsteel.data.HistoryEntry.list(j.optJSONArray("actions"))
        assertEquals(listOf("b2", "a1"), past.map { it.flowId })
        assertEquals("Round 2", past[0].round)
        assertEquals(listOf(9, 8, 2), past[0].rolls[0].final)
        assertEquals(2, past[0].rolls[0].successes)
        assertNull(past[1].round)
        assertTrue(past[1].yours && past[1].rolls.isEmpty())
    }

    @Test fun parsesCreaturesBeforeYou() {
        val waiting = Initiative.from(JSONObject(
            """{"ok":true,"combat_active":true,"my_turn":false,"me":{"combatant_id":4,"creatures_before":3}}"""))
        assertEquals(3, waiting.creaturesBefore)
        // An older server does not say.
        assertNull(Initiative.from(JSONObject("""{"ok":true,"combat_active":true,"me":{"combatant_id":4}}""")).creaturesBefore)
    }

    @Test fun parsesPromptsTargetsAndFlows() {
        val j = JSONObject("""
            {"ok":true,"combat_active":true,"round_label":"Round 1","my_turn":false,"options":[],"requests":[],
             "targets":[{"combatant_id":5,"name":"Wolf","enemy":true,"dying":false}],
             "prompts":[
               {"flow_id":"f1","task_id":"t1","kind":"choice","step":"defense","title":"Choose your defense",
                "body":"Ash attacks you.","status":"waiting","summary":null,
                "options":[{"value":"none","label":"No defense","summary":"No defense","group":"none",
                            "group_label":"No defense","dice":null,"disabled":false},
                           {"value":"dodge|2","label":"2","summary":"Dodge — 2 dice","group":"dodge",
                            "group_label":"Dodge","dice":2,"disabled":false}]},
               {"flow_id":"f1","task_id":"t2","kind":"roll","step":"roll:defender","title":"Roll Dodge","body":"",
                "status":"submitted","summary":"9 7 → 2 successes",
                "roll":{"name":"Dodge","dice_count":2,"tn":7,"starting_value":0,"positive_reroll":1,"negative_reroll":0},
                "all_rolls":[{"task_id":"t9","owner":"Ash","name":"Attack","dice_count":10,"tn":9,"starting_value":-1,
                              "positive_reroll":0,"negative_reroll":0,"status":"waiting","summary":null},
                             {"task_id":"t2","owner":"Garroth","name":"Dodge","dice_count":2,"tn":7,"starting_value":0,
                              "positive_reroll":1,"negative_reroll":0,"status":"submitted","summary":"9 7 → 2 successes"}]}],
             "busy":true,
             "flows":[{"flow_id":"f2","stage":"respond","summary":"Rapier — 4 dice at Wolf","pool_cost":6,
                       "tasks":[{"step":"defense","owner":"Wolf","status":"waiting","summary":null}]}]}
        """.trimIndent())
        val i = Initiative.from(j)
        assertEquals("Wolf", i.targets.single().name)
        val defense = i.prompts[0]
        assertTrue(defense.waiting)
        assertEquals(2, defense.options[1].dice)
        assertNull(defense.options[0].dice)
        val roll = i.prompts[1]
        assertEquals(false, roll.waiting)
        assertEquals(1, roll.roll!!.positiveReroll)
        assertEquals(6, i.flows.single().poolCost)
        assertTrue(i.busy)
        assertEquals(listOf("Ash", "Garroth"), roll.allRolls.map { it.owner })
        assertEquals(-1, roll.allRolls[0].startingValue)
    }

    @Test fun spellOptionsSayWhatTheyTarget() {
        val j = JSONObject("""
            {"ok":true,"combat_active":true,"round_label":"Round 1","my_turn":true,"requests":[],
             "targets":[{"combatant_id":5,"name":"Wolf","enemy":true,"dying":false,"self":false},
                        {"combatant_id":1,"name":"Ash (you)","enemy":false,"dying":false,"self":true}],
             "options":[
               {"key":"cast:Heal","label":"Cast: Heal","name":"Heal","kind":"cast","tier":0,"target":"creature",
                "category":"main","detail":"","dice":[],"pool_cost":4,"mana_cost":1},
               {"key":"cast:Sift","label":"Cast: Sift","name":"Sift","kind":"cast","tier":0,"target":"area",
                "category":"main","detail":"","dice":[],"pool_cost":4,"mana_cost":1},
               {"key":"attack:Rapier","label":"Attack: Rapier","name":"Rapier","kind":"attack",
                "category":"main","detail":"","dice":[],"pool_cost":0,"mana_cost":0}]}
        """.trimIndent())
        val i = Initiative.from(j)
        assertTrue(i.options[0].needsTarget)
        assertEquals(false, i.options[1].needsTarget)
        assertTrue(i.options[2].needsTarget)
        assertTrue(i.targets.last().self)
    }

    // A phone on a new Wi-Fi, still remembering the server from the last one.
    @Test fun aRememberedServerIsNeverShownAsTheServer() {
        val rows = ConnectionText.rows(
            server = null, remembered = "http://192.168.1.163:4567", searching = false,
            last = SearchReport(rememberedFailed = "http://192.168.1.163:4567", probed = listOf("10.0.41.255", "255.255.255.255")))
        assertEquals(listOf(
            "Server" to "Not connected",
            "Last server" to "http://192.168.1.163:4567 \u2014 did not answer",
            "Search" to "No reply to the broadcast on 10.0.41.255, 255.255.255.255"), rows)
    }

    @Test fun aConnectionShowsOnlyItsServer() {
        assertEquals(listOf("Server" to "http://10.0.41.20:4567"),
            ConnectionText.rows("http://10.0.41.20:4567", "http://10.0.41.20:4567", false, SearchReport(found = "http://10.0.41.20:4567")))
    }

    @Test fun theSearchRowSaysWhatTheSearchDid() {
        fun rows(searching: Boolean, last: SearchReport?) =
            ConnectionText.rows(null, "http://192.168.1.163:4567", searching, last).toMap()
        // The last search's result is not shown as this one's.
        val running = rows(true, SearchReport(rememberedFailed = "http://192.168.1.163:4567", probed = listOf("10.0.41.255")))
        assertEquals("Searching\u2026", running["Search"])
        assertEquals("http://192.168.1.163:4567", running["Last server"])
        assertNull(rows(false, null)["Search"])
        assertEquals("http://192.168.1.163:4567 answered the broadcast, but the connection failed",
            rows(false, SearchReport(probed = listOf("192.168.1.255"), found = "http://192.168.1.163:4567"))["Search"])
        assertEquals("Could not send the broadcast: SocketException: sendto failed: EPERM (Operation not permitted)",
            rows(false, SearchReport(probeError = "SocketException: sendto failed: EPERM (Operation not permitted)"))["Search"])
    }

    @Test fun labelsEachOfThePhonesAddresses() {
        fun net(nic: String, address: String, prefix: Int) =
            ServerLocator.LocalNet(nic, java.net.InetAddress.getByName(address) as java.net.Inet4Address, prefix, null)
        val nets = listOf(net("v4-rmnet2", "192.0.0.4", 32), net("tun0", "10.1.10.1", 32), net("wlan0", "10.0.41.126", 23))
        assertEquals(listOf("Wi-Fi 10.0.41.126/23", "Mobile data 192.0.0.4/32", "VPN 10.1.10.1/32"), ServerLocator.describe(nets))
        // Android's own answer wins over the name; an interface neither knows keeps its name.
        assertEquals("VPN", ServerLocator.kind("wlan0", mapOf("wlan0" to "VPN")))
        assertEquals("Mobile data", ServerLocator.kind("v4-rmnet2", mapOf("rmnet2" to "Mobile data")))
        assertEquals(listOf("p2p0 192.168.49.1/24"), ServerLocator.describe(listOf(net("p2p0", "192.168.49.1", 24))))
    }

    // The phone left the DM's hotspot for the venue's Wi-Fi (device-logs, 2026-12-03).
    @Test fun saysWhenThePhoneIsOnAnotherNetworkThanTheServer() {
        fun net(nic: String, address: String, prefix: Int) =
            ServerLocator.LocalNet(nic, java.net.InetAddress.getByName(address) as java.net.Inet4Address, prefix, null)
        val venue = listOf(net("tun0", "10.1.10.1", 32), net("wlan0", "10.30.34.219", 16))
        val (title, text) = ConnectionText.otherNetwork("10.42.0.1", "Crimson Steel", venue)!!
        assertEquals("Not on the hotspot", title)
        assertEquals("This phone last reached the server over the hotspot \"Crimson Steel\" and is now on another " +
            "Wi-Fi network (10.30.34.219). Join \"Crimson Steel\" again: the app reconnects by itself.", text)
        val plain = ConnectionText.otherNetwork("192.168.1.163", null, venue)!!
        assertEquals("On a different Wi-Fi network", plain.first)
        assertTrue(plain.second.startsWith("The server was last at 192.168.1.163, which is not on this phone's Wi-Fi network (10.30.34.219)."))
    }

    @Test fun saysNothingOfAnotherNetworkWhenTheServerIsOnThisOne() {
        fun net(nic: String, address: String, prefix: Int) =
            ServerLocator.LocalNet(nic, java.net.InetAddress.getByName(address) as java.net.Inet4Address, prefix, null)
        // Same network: the server is just not answering.
        assertNull(ConnectionText.otherNetwork("10.42.0.1", "Crimson Steel", listOf(net("wlan0", "10.42.0.191", 24))))
        assertNull(ConnectionText.otherNetwork("10.30.200.7", null, listOf(net("wlan0", "10.30.34.219", 16))))
        // Only a VPN's tunnel or mobile data: that is the "Not on Wi-Fi" screen's to say.
        assertNull(ConnectionText.otherNetwork("10.42.0.1", null, listOf(net("tun0", "10.1.10.1", 32), net("v4-rmnet2", "192.0.0.4", 32))))
        // Android's own answer for an interface wins over its name.
        assertNull(ConnectionText.otherNetwork("10.42.0.1", null, listOf(net("wlan0", "10.30.34.219", 16)), mapOf("wlan0" to "VPN")))
        // A server remembered by name tells nothing.
        assertNull(ConnectionText.otherNetwork("dm-laptop.local", null, listOf(net("wlan0", "10.30.34.219", 16))))
    }

    // Android is asked to rejoin the hotspot only when the phone is off the server's network (HotspotHold).
    @Test fun tellsWhetherThePhoneIsOnTheServersNetwork() {
        fun net(nic: String, address: String, prefix: Int) =
            ServerLocator.LocalNet(nic, java.net.InetAddress.getByName(address) as java.net.Inet4Address, prefix, null)
        assertTrue(ConnectionText.onServersNetwork("10.42.0.1", listOf(net("wlan0", "10.42.0.191", 24))))
        // A phone on two Wi-Fi networks at once: its own, and the hotspot the app holds.
        assertTrue(ConnectionText.onServersNetwork("10.42.0.1", listOf(net("wlan0", "10.30.34.219", 16), net("wlan1", "10.42.0.77", 24))))
        assertFalse(ConnectionText.onServersNetwork("10.42.0.1", listOf(net("wlan0", "10.30.34.219", 16))))
        // No Wi-Fi at all, or only a VPN's tunnel.
        assertFalse(ConnectionText.onServersNetwork("10.42.0.1", emptyList()))
        assertFalse(ConnectionText.onServersNetwork("10.42.0.1", listOf(net("tun0", "10.42.0.9", 24))))
        assertFalse(ConnectionText.onServersNetwork("dm-laptop.local", listOf(net("wlan0", "10.42.0.191", 24))))
    }

    // --- LanRoute: the app's connections only go over Wi-Fi (the DM's rule, 2026-12-04) ---

    private fun wifi(validated: Boolean = true) = LanRoute.Link("wifi", "Wi-Fi", listOf("10.42.0.182" to 24), validated = validated)
    private val mobile = LanRoute.Link("mobile", "Mobile data", listOf("192.0.0.4" to 32))
    private fun vpn(over: String?) = LanRoute.Link("vpn", "VPN", listOf("10.1.10.1" to 32), over = over)
    private fun on(link: LanRoute.Link<String>, main: LanRoute.Link<String>?) = LanRoute.Route.On(link, main)

    // The hotspot had no internet, and every connection left from the VPN's address (device log, 2026-12-04).
    @Test fun opensConnectionsOnTheWifiItselfWhenThePhoneSendsThemOverMobileData() {
        val hotspot = wifi(validated = false)
        // Mobile data is the phone's main network.
        assertEquals(on(hotspot, mobile), LanRoute.route("10.42.0.1", listOf(hotspot, mobile), "mobile"))
        // A VPN or firewall app over mobile data has the app's connections.
        assertEquals(on(hotspot, vpn("Mobile data")), LanRoute.route("10.42.0.1", listOf(hotspot, mobile, vpn("Mobile data")), "vpn"))
        // The phone has no main network.
        assertEquals(on(hotspot, null), LanRoute.route("10.42.0.1", listOf(hotspot), null))
        // A wired network counts like Wi-Fi.
        val wired = LanRoute.Link("eth", "Ethernet", listOf("192.168.7.20" to 24), validated = false)
        assertEquals(on(wired, mobile), LanRoute.route("192.168.7.1", listOf(wired, mobile), "mobile"))
        // A server beyond the Wi-Fi's own addresses, or known by name: through the Wi-Fi all the same.
        assertEquals(on(hotspot, mobile), LanRoute.route("192.168.1.163", listOf(hotspot, mobile), "mobile"))
        assertEquals(on(hotspot, mobile), LanRoute.route("dm-laptop.local", listOf(hotspot, mobile), "mobile"))
        // The phone's route leads over one Wi-Fi or wired network, and the server is on another.
        assertEquals(on(wired, wifi()), LanRoute.route("192.168.7.1", listOf(wifi(), wired), "wifi"))
    }

    @Test fun takesThePhonesOwnRouteWhenItLeadsOverWifi() {
        val own = LanRoute.Route.Own
        // The server's Wi-Fi is the phone's main network.
        assertEquals(own, LanRoute.route("10.42.0.1", listOf(wifi(), mobile), "wifi"))
        assertEquals(own, LanRoute.route("10.42.0.1", listOf(wifi(validated = false)), "wifi"))
        // A VPN or firewall app over Wi-Fi: the player's rule for Wi-Fi stands.
        assertEquals(own, LanRoute.route("10.42.0.1", listOf(wifi(), mobile, vpn("Wi-Fi")), "vpn"))
        // A server beyond the Wi-Fi's own addresses: the Wi-Fi's router knows the way.
        assertEquals(own, LanRoute.route("192.168.1.163", listOf(wifi(), mobile), "wifi"))
    }

    @Test fun sendsNothingWithoutWifi() {
        val none = LanRoute.Route.None
        assertEquals(none, LanRoute.route("10.42.0.1", listOf(mobile), "mobile"))
        assertEquals(none, LanRoute.route("10.1.10.7", listOf(mobile, vpn("Mobile data")), "vpn"))
        assertEquals(none, LanRoute.route("10.42.0.1", emptyList<LanRoute.Link<String>>(), null))
        // The phone's own hotspot is no network of Android's: what is addressed to it goes straight there.
        assertEquals(LanRoute.Route.Own, LanRoute.route("192.168.43.20", listOf(mobile), "mobile") { true })
    }

    @Test fun knowsANetworkThePhoneHostsItself() {
        fun net(nic: String, address: String, prefix: Int) =
            ServerLocator.LocalNet(nic, java.net.InetAddress.getByName(address) as java.net.Inet4Address, prefix, null)
        val nets = listOf(net("v4-rmnet2", "192.0.0.4", 32), net("ap0", "192.168.43.1", 24), net("wlan0", "10.42.0.182", 24))
        val androids = setOf("192.0.0.4", "10.42.0.182")
        assertTrue(LanRoute.hostedHere("192.168.43.20", nets, androids))
        // Not one of Android's networks, and not mobile data or a VPN's tunnel by its name.
        assertFalse(LanRoute.hostedHere("10.42.0.1", nets, androids))
        assertFalse(LanRoute.hostedHere("10.9.0.7", listOf(net("tun0", "10.9.0.2", 24), net("rmnet1", "10.9.0.3", 24)), emptySet()))
        assertFalse(LanRoute.hostedHere("dm-laptop.local", nets, androids))
    }

    // A broadcast to 255.255.255.255 follows the phone's own route.
    @Test fun tellsWhetherThePhonesOwnRouteLeadsOverWifi() {
        assertTrue(LanRoute.ownRouteLocal(listOf(wifi(), mobile), "wifi"))
        assertTrue(LanRoute.ownRouteLocal(listOf(wifi(), mobile, vpn("Wi-Fi")), "vpn"))
        assertFalse(LanRoute.ownRouteLocal(listOf(wifi(validated = false), mobile), "mobile"))
        assertFalse(LanRoute.ownRouteLocal(listOf(wifi(validated = false), mobile, vpn("Mobile data")), "vpn"))
        assertFalse(LanRoute.ownRouteLocal(listOf(wifi()), null))
    }

    // The probe never goes out on mobile data or into a VPN's tunnel.
    @Test fun searchesOnlyOnWifi() {
        fun net(nic: String, address: String, prefix: Int, broadcast: String?) = ServerLocator.LocalNet(nic,
            java.net.InetAddress.getByName(address) as java.net.Inet4Address, prefix, broadcast?.let { java.net.InetAddress.getByName(it) })
        fun targets(nets: List<ServerLocator.LocalNet>, known: Map<String, String> = emptyMap(), everywhere: Boolean) =
            ServerLocator.targets(nets, known, everywhere).map { it.hostAddress }
        val nets = listOf(net("v4-rmnet2", "192.0.0.4", 32, null), net("tun0", "10.1.10.1", 32, null),
            net("rmnet1", "10.90.4.2", 30, "10.90.4.3"), net("wlan0", "10.42.0.182", 24, "10.42.0.255"))
        // The phone's own route leads over mobile data: only the Wi-Fi's own broadcast address.
        assertEquals(listOf("10.42.0.255"), targets(nets, everywhere = false))
        assertEquals(listOf("10.42.0.255", "255.255.255.255"), targets(nets, everywhere = true))
        // Android's own answer for an interface wins over its name.
        assertEquals(emptyList<String>(), targets(nets, mapOf("wlan0" to "VPN"), everywhere = false))
        // A network the phone hosts itself (its own hotspot) is searched too.
        assertEquals(listOf("192.168.43.255"), targets(listOf(net("ap0", "192.168.43.1", 24, "192.168.43.255")), everywhere = false))
        // No Wi-Fi: nowhere to search.
        assertEquals(emptyList<String>(), targets(listOf(net("v4-rmnet2", "192.0.0.4", 32, null)), everywhere = false))
    }

    // Before Android 9 a VPN does not say what it runs over.
    @Test fun worksOutWhatAVpnRunsOver() {
        fun over(links: List<LanRoute.Link<String>>) = LanRoute.nameCarriers(links).first { it.kind == "VPN" }.over
        assertEquals("Wi-Fi", over(listOf(wifi(), mobile, vpn(null))))
        assertEquals("Mobile data", over(listOf(wifi(validated = false), mobile, vpn(null))))
        assertEquals("Wi-Fi", over(listOf(wifi(validated = false), vpn(null))))
        assertNull(over(listOf(vpn(null))))
        // What Android says stands.
        assertEquals("Mobile data", over(listOf(wifi(), mobile, vpn("Mobile data"))))
        // So a VPN over a Wi-Fi with internet is not gone around on an older phone either.
        val home = LanRoute.nameCarriers(listOf(wifi(), mobile, vpn(null)))
        assertEquals(LanRoute.Route.Own, LanRoute.route("10.42.0.1", home, "vpn"))
        val offline = LanRoute.nameCarriers(listOf(wifi(validated = false), mobile, vpn(null)))
        assertEquals("wifi", (LanRoute.route("10.42.0.1", offline, "vpn") as LanRoute.Route.On).link.handle)
    }

    @Test fun saysHowTheAppReachesTheServer() {
        val hotspot = wifi(validated = false)
        assertEquals("Straight over Wi-Fi, which has no internet. Everything else on the phone uses mobile data.",
            LanRoute.describe(hotspot, mobile))
        assertEquals("Straight over Wi-Fi, which has no internet. Everything else on the phone uses mobile data, through a VPN.",
            LanRoute.describe(hotspot, vpn("Mobile data")))
        assertEquals("Straight over Wi-Fi.", LanRoute.describe(wifi(), null))
    }

    @Test fun saysWhatToChangeWhenAndroidKeepsTheAppOffTheWifi() {
        val hotspot = wifi(validated = false)
        val held = LanRoute.refusalText(hotspot, vpn("Mobile data"), vpn = true)
        assertEquals("This phone's Wi-Fi has no internet, so Android sends the phone's connections over mobile data. " +
            "A VPN or firewall app (for example NetGuard) then keeps Crimson Steel off the Wi-Fi, and Crimson Steel " +
            "does not use mobile data.\n\nTurn mobile data off, or choose to stay connected when Android says the Wi-Fi " +
            "has no internet.", held)
        // The player's rule for mobile data in that app is theirs: the app does not ask for it to be lifted.
        assertFalse("allow" in held.lowercase())
        assertEquals("This phone's Wi-Fi has no internet, so Android sends the phone's connections over mobile data. " +
            "Android would not let Crimson Steel use the Wi-Fi itself.\n\nTurn mobile data off, or choose to stay " +
            "connected when Android says the Wi-Fi has no internet.",
            LanRoute.refusalText(hotspot, mobile, vpn = false))
        assertEquals("Android sends this phone's connections over mobile data, not its Wi-Fi. A VPN or firewall app " +
            "(for example NetGuard) then keeps Crimson Steel off the Wi-Fi, and Crimson Steel does not use mobile data." +
            "\n\nTurn mobile data off.",
            LanRoute.refusalText(wifi(), vpn("Mobile data"), vpn = true))
        assertEquals("Android does not send this phone's connections over its Wi-Fi. A VPN or firewall app (for example " +
            "NetGuard) keeps Crimson Steel off the Wi-Fi.\n\nLeave Crimson Steel out of that app.",
            LanRoute.refusalText(wifi(), null, vpn = true))
    }

    @Test fun tellsARefusedNetworkFromAnUnreachableServer() {
        val bind = java.net.SocketException("Binding socket to network 157 failed: EPERM (Operation not permitted)")
        assertTrue(LanRoute.isRefusal(bind))
        assertTrue(LanRoute.isRefusal(java.io.IOException("could not connect", bind)))
        assertFalse(LanRoute.isRefusal(java.net.SocketTimeoutException(
            "failed to connect to /10.42.0.1 (port 4567) from /10.1.10.1 (port 38176) after 4000ms")))
        assertFalse(LanRoute.isRefusal(java.io.IOException()))
        // The phone's own firewall keeps the app off every network.
        assertTrue(LanRoute.isRefusal(java.net.ConnectException(
            "failed to connect to /10.42.0.1 (port 4567) from /:: (port 0) after 4000ms: connect failed: EPERM (Operation not permitted)")))
        // The Wi-Fi went away meanwhile.
        assertFalse(LanRoute.isRefusal(java.net.SocketException("Binding socket to network 157 failed: ENONET (Machine is not on the network)")))
        // Something else that was not permitted.
        assertFalse(LanRoute.isRefusal(java.net.SocketException("recvfrom failed: EPERM (Operation not permitted)")))
    }

    @Test fun listsThePhonesNetworksForTheLog() {
        assertEquals("Wi-Fi 10.42.0.182/24, no internet; Mobile data 192.0.0.4/32; " +
            "VPN over mobile data 10.1.10.1/32, takes this app's connections",
            LanRoute.summary(listOf(wifi(validated = false), mobile, vpn("Mobile data")), "vpn"))
        assertEquals("Wi-Fi (no IPv4 address), takes this app's connections",
            LanRoute.summary(listOf(LanRoute.Link("wifi", "Wi-Fi", emptyList())), "wifi"))
        assertEquals("none", LanRoute.summary(emptyList(), null))
        // What a failed search watches for a change in.
        assertEquals("VPN over mobile data", LanRoute.title(vpn("Mobile data")))
        assertEquals("Wi-Fi", LanRoute.title(wifi()))
        assertEquals("none", LanRoute.title(null))
    }

    // A request Android would not put on the Wi-Fi fails there: made again on the phone's own route, it would go over mobile data.
    @Test fun makesARequestOnceAndTellsWhyItFailed() {
        val cookies = object : CookieStore { override var deviceCookie: String? = null }
        val refused = java.net.SocketException("Binding socket to network 157 failed: EPERM (Operation not permitted)")
        var opened = 0
        val told = mutableListOf<java.io.IOException>()
        val api = Api(ServerInfo("10.42.0.1", 4567, ""), cookies, opener = { opened++; throw refused }, failed = { told += it })
        assertTrue(runCatching { api.get("/api/hello") }.exceptionOrNull() === refused)
        assertEquals(1, opened)
        assertEquals(listOf<java.io.IOException>(refused), told)
        assertTrue(runCatching { api.postForm("/inventory/equip", mapOf("index" to "0")) }.exceptionOrNull() === refused)
        assertEquals(2, opened)
        assertEquals(2, told.size)
        api.eventsFailed(refused)
        assertEquals(3, told.size)
    }
}
