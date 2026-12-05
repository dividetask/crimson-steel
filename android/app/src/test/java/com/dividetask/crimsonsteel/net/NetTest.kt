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

    // --- LanRoute: the server's Wi-Fi is not the network the phone sends its connections to ---

    private fun wifi(validated: Boolean = true) = LanRoute.Link("wifi", "Wi-Fi", listOf("10.42.0.182" to 24), validated = validated)
    private val mobile = LanRoute.Link("mobile", "Mobile data", listOf("192.0.0.4" to 32))
    private fun vpn(over: String?) = LanRoute.Link("vpn", "VPN", listOf("10.1.10.1" to 32), over = over)

    // The hotspot had no internet, and every connection left from the VPN's address (device log, 2026-12-04).
    @Test fun opensConnectionsOnTheServersWifiWhenThePhoneSendsThemElsewhere() {
        val hotspot = wifi(validated = false)
        // Mobile data is the phone's main network.
        assertEquals(hotspot, LanRoute.pick("10.42.0.1", listOf(hotspot, mobile), "mobile"))
        // A VPN or firewall app over mobile data has the app's connections.
        assertEquals(hotspot, LanRoute.pick("10.42.0.1", listOf(hotspot, mobile, vpn("Mobile data")), "vpn"))
        // The phone has no main network.
        assertEquals(hotspot, LanRoute.pick("10.42.0.1", listOf(hotspot), null))
        // A wired network counts like Wi-Fi.
        val wired = LanRoute.Link("eth", "Ethernet", listOf("192.168.7.20" to 24), validated = false)
        assertEquals(wired, LanRoute.pick("192.168.7.1", listOf(wired, mobile), "mobile"))
    }

    @Test fun leavesTheRouteToThePhoneWhenItsConnectionsReachTheServer() {
        // The server's Wi-Fi is the phone's main network.
        assertNull(LanRoute.pick("10.42.0.1", listOf(wifi(), mobile), "wifi"))
        assertNull(LanRoute.pick("10.42.0.1", listOf(wifi(validated = false)), "wifi"))
        // A VPN or firewall app over that Wi-Fi: the player's rule for Wi-Fi stands.
        assertNull(LanRoute.pick("10.42.0.1", listOf(wifi(), mobile, vpn("Wi-Fi")), "vpn"))
        // The server is on none of the phone's networks, or is known by name.
        assertNull(LanRoute.pick("192.168.1.163", listOf(wifi(validated = false), mobile), "mobile"))
        assertNull(LanRoute.pick("dm-laptop.local", listOf(wifi(validated = false), mobile), "mobile"))
        // Mobile data and a VPN's tunnel are not where a server is.
        assertNull(LanRoute.pick("10.1.10.7", listOf(mobile, vpn("Mobile data")), "vpn"))
        assertNull(LanRoute.pick("10.42.0.1", emptyList<LanRoute.Link<String>>(), null))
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
        assertNull(LanRoute.pick("10.42.0.1", home, "vpn"))
        val offline = LanRoute.nameCarriers(listOf(wifi(validated = false), mobile, vpn(null)))
        assertEquals("wifi", LanRoute.pick("10.42.0.1", offline, "vpn")?.handle)
    }

    @Test fun saysHowTheAppReachesTheServer() {
        val hotspot = wifi(validated = false)
        assertEquals("Straight over Wi-Fi, which has no internet. Everything else on the phone uses mobile data.",
            LanRoute.describe(hotspot, mobile))
        assertEquals("Straight over Wi-Fi, which has no internet. Everything else on the phone uses mobile data, through a VPN.",
            LanRoute.describe(hotspot, vpn("Mobile data")))
        assertEquals("Straight over Wi-Fi.", LanRoute.describe(wifi(), null))
    }

    @Test fun saysWhatToChangeWhenAndroidKeepsTheAppOffTheServersWifi() {
        val hotspot = wifi(validated = false)
        assertEquals("This phone sends its connections over mobile data, not the Wi-Fi the server is on, because that " +
            "Wi-Fi has no internet. A VPN or firewall app (for example NetGuard) keeps Crimson Steel from using it " +
            "directly: allow Crimson Steel on mobile data in that app, or turn mobile data off.",
            LanRoute.refusalText(hotspot, vpn("Mobile data"), vpn = true))
        assertEquals("This phone sends its connections over mobile data, not the Wi-Fi the server is on, because that " +
            "Wi-Fi has no internet. Android would not let Crimson Steel use it directly. Turn mobile data off.",
            LanRoute.refusalText(hotspot, mobile, vpn = false))
        assertTrue(LanRoute.refusalText(wifi(), null, vpn = true).startsWith(
            "This phone sends its connections over another network, not the Wi-Fi the server is on. A VPN or firewall app"))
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
        // After the request went out, it is not made twice.
        assertFalse(LanRoute.isRefusal(java.net.SocketException("recvfrom failed: EPERM (Operation not permitted)")))
    }

    @Test fun listsThePhonesNetworksForTheLog() {
        assertEquals("Wi-Fi 10.42.0.182/24, no internet; Mobile data 192.0.0.4/32; " +
            "VPN over mobile data 10.1.10.1/32, takes this app's connections",
            LanRoute.summary(listOf(wifi(validated = false), mobile, vpn("Mobile data")), "vpn"))
        assertEquals("Wi-Fi (no IPv4 address), takes this app's connections",
            LanRoute.summary(listOf(LanRoute.Link("wifi", "Wi-Fi", emptyList())), "wifi"))
        assertEquals("none", LanRoute.summary(emptyList(), null))
    }

    // A request the phone would not put on the server's Wi-Fi is made once more, on the route the app takes next.
    @Test fun makesARequestAgainWhenTheRouteChanges() {
        val cookies = object : CookieStore { override var deviceCookie: String? = null }
        val refused = java.net.SocketException("Binding socket to network 157 failed: EPERM (Operation not permitted)")
        var opened = 0
        var asked = 0
        val api = Api(ServerInfo("10.42.0.1", 4567, ""), cookies,
            opener = { opened++; throw if (opened == 1) refused else java.net.SocketTimeoutException("timed out") },
            reroute = { asked++; it === refused })
        val failure = runCatching { api.get("/api/hello") }.exceptionOrNull()
        assertTrue(failure is java.net.SocketTimeoutException)
        assertEquals(2, opened)
        assertEquals(1, asked)
        // No other route to take: the request is made once.
        opened = 0
        val plain = Api(ServerInfo("10.42.0.1", 4567, ""), cookies, opener = { opened++; throw refused })
        assertTrue(runCatching { plain.get("/api/hello") }.exceptionOrNull() === refused)
        assertEquals(1, opened)
    }
}
