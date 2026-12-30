# TODO — Review merge of temp-main into TEMP-PRODUCTION

On 2026-12-17 `temp-main` was merged into `TEMP-PRODUCTION`. Every conflicting
block was resolved in favor of `temp-main`, except `config/release_channel`,
which keeps `production`. The old TEMP-PRODUCTION value of each conflicting
block is recorded below so it can be reviewed. Line numbers point at the
resolved file and are approximate.

## `app.rb`

- [ ] Conflict 1 (around line 69)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 74)

  Old TEMP-PRODUCTION value:

  ````
  require_relative 'lib/explainer_docs'
  require_relative 'lib/design_docs'
  ````

## `config/release_channel`

_Kept the TEMP-PRODUCTION value (branch release flag)._

- [ ] Conflict 1 (around line 1)

  Old TEMP-PRODUCTION value:

  ````
  production
  ````

## `docs/common/abilities/abilities_config.yaml`

- [ ] Conflict 1 (around line 176)

  Old TEMP-PRODUCTION value:

  ````
    Luck: "A twist of fortune — good or bad luck."
  ````

## `docs/common/abilities/modifier_abilities.yaml`

- [ ] Conflict 1 (around line 147)

  Old TEMP-PRODUCTION value:

  ````
    description: "You can see injuries, afflictions, magical saturation, and the life energy flowing through all creatures including the negative life energy of undead. The range of this ability starts at 10 feet and increases by 5 feet every two levels. All creatures can attempt to hide this aura from you and automatically attempt to do so whenever they make a stealth check. This will allow you to make a heal check to identify the details of an affliction affecting a creature within range. This ability does not work if you are blinded."
  ````

- [ ] Conflict 2 (around line 161)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 3 (around line 183)

  Old TEMP-PRODUCTION value:

  ````
    description: "The creature can wrap itself around a Medium or smaller target it hits, enveloping and grappling it. An engulfed victim is blinded, restrained, and unable to breathe until it escapes with a Strength save."
  ````

- [ ] Conflict 4 (around line 221)

  Old TEMP-PRODUCTION value:

  ````
    description: "Choose one type of Perform skill and gain the ability to make performance checks with that skill in place of the performance's associated skills. If you are already trained in the associated skills you may retrain for free. The types of Perform and their associated skills are: Act (Deception, Disguise), Comedy (Deception, Intimidate), Dance (Acrobatics, Use Magic Device), Keyboard Instruments (Persuasion, Intimidate), Oratory (Persuasion, Sense Motive), Percussion (Handle Animal, Intimidate), Sing (Deception, Sense Motive), String (Deception, Persuasion), and Wind (Persuasion, Handle Animal)."
  ````

- [ ] Conflict 5 (around line 226)

  Old TEMP-PRODUCTION value:

  ````
  # --- Feat slot grants (modifiers-pending) -------------------------------
  
  bonus_feat:
    description: "Choose any 1st-level feat."
  
  bonus_racial_feat_halfling:
    description: "Choose any halfling feat."
  
  bonus_racial_feat_gnome:
    description: "Choose any gnome feat."
  
  performance_feat:
    description: "Choose a single feat from the Magical Performance Feat list."
  
  combat_feat:
    description: "Gain a combat feat as a bonus."
  ````

## `docs/common/abilities/spells.yaml`

- [ ] Conflict 1 (around line 368)

  Old TEMP-PRODUCTION value:

  ````
    description: "Give the target one of the following commands: drop, approach, flee, or stay."
  
  ````

- [ ] Conflict 2 (around line 1245)

  Old TEMP-PRODUCTION value:

  ````
    description: "A 20-foot-radius area centered on a point within range is shrouded in magical gloom, lowering the light level there by two steps for the duration. The darkened area is placed on the map as an area shape."
  ````

## `docs/common/abilities/stateful_abilities.yaml`

- [ ] Conflict 1 (around line 14)

  Old TEMP-PRODUCTION value:

  ````
    description: "Each turn the creature mends minor damage equal to its tier plus 1 moderate damage — so faster, higher-tier creatures (which take several turns per round) heal multiple times a round. Each hour it also recovers 1 major damage. While regenerating the creature carries a visible regenerating condition. Regeneration stops working while the creature has unhealed acid or fire damage; that acid or fire damage still heals normally through natural healing, and once it is gone regeneration resumes."
  ````

## `docs/common/abilities/talents.yaml`

- [ ] Conflict 1 (around line 29)

  Old TEMP-PRODUCTION value:

  ````
    mana_cost: 1
    duration: "10 + level turns"
  ````

- [ ] Conflict 2 (around line 35)

  Old TEMP-PRODUCTION value:

  ````
    description: "You can spend a point of mana to enter a rage for 10 turns plus an additional turn per class level. At the end of your rage you are exhausted for 10 minutes. You can enter a rage as a free action but not if you are surprised. While raging you gain the following circumstantial bonuses: one point of damage reduction plus an additional point every 3 levels, and one point of damage resilience, plus an additional point every 2 levels. You also gain a number of rage powers based upon your level. You cannot enter a rage while fatigued or extend your rage unless a power specifically states otherwise."
  ````

- [ ] Conflict 3 (around line 63)

  Old TEMP-PRODUCTION value:

  ````
    description: "Your healing spells or rituals impose less magical saturation. Decrease the magical saturation of your spells by spell level times 2. Red spells (Cantrips) count as ½ level. Cannot reduce saturation below 1."
  
  Domain:
    type: talent
    description: "You may choose 3 domains granted from your god. These domains cannot be anathema to your god. Each domain grants a number of spells known at each Tier. Choosing a domain in your deity's portfolio grants additional abilities. You may cast any Tier 0 or Tier 1 spells granted from your domain. At level 4 you may cast any Tier 2 spells granted by your domain. All spells gained through your domain must be cast using Invocation."
  ````

- [ ] Conflict 4 (around line 227)

  Old TEMP-PRODUCTION value:

  ````
    description: "You may make Nature (Survival) checks to create a simple poison. These poisons last 1 week and may only be used by you. They deal minor Dexterity damage with an affliction frequency of 1/round. Each Nature success gives a single dose. At level 5 you can choose to make Strength poisons instead."
  ````

- [ ] Conflict 5 (around line 241)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 6 (around line 304)

  Old TEMP-PRODUCTION value:

  ````
    description: "Create a magical performance using any perform skill to create magical effects depending upon the type of performance. Magical performances cost a main action and a point of mana each turn. You can only use this ability with perform skills advanced with this class, and perform skills used for magical performance cannot be advanced by any other class."
  
  Bardic Spellcasting:
    type: talent
    description: "Learn a number of spells that can be cast as a main action while maintaining a magical performance. Spells need not be prepared each day. Casting outside a performance takes twice as long. See the table for the number of spells known."
  ````

- [ ] Conflict 7 (around line 325)

  Old TEMP-PRODUCTION value:

  ````
    activation_time: main
    range: Self
    target: self
    mana_cost: 1
    duration: "1 turn"
    skills: [perform_]
    description: "Use your magical performance to inspire your allies. Roll a perform check and gain a point of luck for each success rolled. Luck points gained in this manner last until the start of your next turn and can be spent to grant a luck bonus on another creature's check. You must decide how much luck you will spend on a check before the dice are rolled, and each point of luck will allow that creature to reroll a single die. Dice can never be rerolled more then once."
    channel:
      mode: reservoir
      description: "Make a Performance check; each Success grants one point of luck."
    reservoir:
      fill:
        source: check_successes
        ratio: 1
      discharge:
        action: reaction
        amount: "1..reservoir"
        description: "Spend luck to allow target roll to reroll low rolls."
  ````

- [ ] Conflict 8 (around line 333)

  Old TEMP-PRODUCTION value:

  ````
    description: "Use your magical performance to distract your enemies. You may use luck points gained from Bardic Inspiration to force enemies to reroll dice. You must decide how much luck you will spend on a check before the dice are rolled, and each point of luck will allow you to force a creature to reroll a single die of your choice. Dice can never be rerolled more then once."
  ````

- [ ] Conflict 9 (around line 395)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/conditions/conditions_effect_names.yaml`

- [ ] Conflict 1 (around line 77)

  Old TEMP-PRODUCTION value:

  ````
      description: "Each turn the creature mends minor damage equal to its tier plus 1 moderate, and 1 major each hour. Suppressed while it carries unhealed acid or fire damage (which still heals normally)."
      mechanics:
        - kind: display
          text: "Regeneration: tier minor + 1 moderate per turn, 1 major/hour; stops while unhealed acid or fire damage remains."
  ````

- [ ] Conflict 2 (around line 353)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/creatures/class_descriptions.yaml`

- [ ] Conflict 1 (around line 8)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 23)

  Old TEMP-PRODUCTION value:

  ````
  # Only base playable Classes appear (archetypes such as Ranger and Arcane
  # Trickster, and npc_class Classes, are never listed, so they need no entry).
  ````

- [ ] Conflict 3 (around line 34)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 4 (around line 41)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 5 (around line 48)

  Old TEMP-PRODUCTION value:

  ````
  
  druid:
    summary: "A guardian of the wild who wields the full breadth of Nature magic."
    armor: "Light armor, medium armor (nonmetal), wooden shields"
    weapons: "Simple weapons"
  ````

- [ ] Conflict 6 (around line 62)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 7 (around line 69)

  Old TEMP-PRODUCTION value:

  ````
  
  monk:
    summary: "A martial artist who channels ki into stunning, unarmed precision."
    armor: "None"
    weapons: "Simple weapons, unarmed strikes"
  ````

- [ ] Conflict 8 (around line 76)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 9 (around line 83)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/creatures/creatures_advancement.yaml`

- [ ] Conflict 1 (around line 57)

  Old TEMP-PRODUCTION value:

  ````
  #                       Spell Tier (Bard). `tiers` lists the Tiers tracked and
  #                       `by_level` gives the per-Tier counts at each class
  #                       level (positional with `tiers`); creation uses the
  #                       CREATION_LEVEL row as the per-Tier caps.
  #               domain  the Creature picks a deity + domain instead of
  #                       individual spells (Cleric); the domain's spell
  #                       list is granted via deities.yaml.
  ````

- [ ] Conflict 2 (around line 82)

  Old TEMP-PRODUCTION value:

  ````
  #   cost    — points mode only: formula in `tier` for one spell's cost.
  #             The result is floored to an integer, so a Tier 0 spell
  #             costs 1 (not 1.5).
  #   tiers / by_level — tiered_count mode only: the Spell Tiers tracked and the
  #             number of each known per class level (see the Bard).
  ````

- [ ] Conflict 3 (around line 207)

  Old TEMP-PRODUCTION value:

  ````
      spell_selection:
        mode: tiered_count
        filter: perform
        tiers: [0, 1, 2]
        by_level:
          "1": [4, 2, 0]
          "2": [5, 3, 0]
          "3": [6, 4, 0]
          "4": [6, 5, 0]
          "5": [6, 6, 0]
          "6": [6, 6, 2]
  ````

- [ ] Conflict 4 (around line 240)

  Old TEMP-PRODUCTION value:

  ````
        "1": [see_injury, improved_healing, domain]
        "2": [channel_divinity, turn_undead, casting_feat]
        "5": [destroy_undead]
      granted_spells:
        - Heal
        - Ward
        - Standard Surgery
  ````

- [ ] Conflict 5 (around line 416)

  Old TEMP-PRODUCTION value:

  ````
        "3": [arcane_spellcasting, combat_trickery, mage_hand_legerdemain]
      aligned_proficiencies:
        - arcana
      spell_selection:
        mode: tiered_count
        filter: any
        tiers: [0, 1]
        by_level:
          "1": [0, 0]
          "2": [0, 0]
          "3": [3, 3]
          "4": [4, 3]
          "5": [4, 4]
  
    poisoner:
      parent_class: rogue
      ability_progression:
        "3": [precise_poisoner, poison_crafter]
  
    ranger:
      parent_class: druid
      martial_advancement: aligned
  ````

- [ ] Conflict 6 (around line 448)

  Old TEMP-PRODUCTION value:

  ````
        "1": [arcane_spellcasting]
  ````

- [ ] Conflict 7 (around line 498)

  Old TEMP-PRODUCTION value:

  ````
    commoner:
  ````

## `docs/common/creatures/creatures_data_general_green_tier.example.yaml`

- [ ] Conflict 1 (around line 23)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/creatures/creatures_data_general_orange_tier.example.yaml`

- [ ] Conflict 1 (around line 40)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 56)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/creatures/creatures_data_general_yellow_tier.example.yaml`

- [ ] Conflict 1 (around line 23)

  Old TEMP-PRODUCTION value:

  ````
        classes:
          feral: 8
  ````

- [ ] Conflict 2 (around line 38)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 3 (around line 43)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/creatures/creatures_data_humanoids.example.yaml`

- [ ] Conflict 1 (around line 27)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 43)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 3 (around line 59)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 4 (around line 71)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 5 (around line 76)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 6 (around line 105)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 7 (around line 120)

  Old TEMP-PRODUCTION value:

  ````
            skills: [acrobatics, perception, sleight_of_hand, stealth, survival]
  ````

- [ ] Conflict 8 (around line 137)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 9 (around line 149)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 10 (around line 154)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 11 (around line 169)

  Old TEMP-PRODUCTION value:

  ````
            skills: [healing, nature, perception, survival]
  ````

## `docs/common/creatures/creatures_data_rise_of_the_slavelords.example.yaml`

- [ ] Conflict 1 (around line 100)

  Old TEMP-PRODUCTION value:

  ````
          choices: { deity: Mortheth }
  ````

- [ ] Conflict 2 (around line 104)

  Old TEMP-PRODUCTION value:

  ````
      skill_table: [athletics, perception, religion, restricted_magic, sense_motive, healing]
  ````

## `docs/common/creatures/creatures_race.yaml`

- [ ] Conflict 1 (around line 14)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 341)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/encounter/encounter_glossary.md`

- [ ] Conflict 1 (around line 157)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/equipment/equipment_config.yaml`

- [ ] Conflict 1 (around line 325)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 559)

  Old TEMP-PRODUCTION value:

  ````
      damage_rider:
        dice: 4
        on_success:
          kind: damage
          damage_type: from_weapon
          amount: 1
          severity: major
        on_failure:
          kind: self_damage
  ````

## `docs/common/equipment/loot_tables.yaml`

- [ ] Conflict 1 (around line 634)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `docs/common/ui/class_list_stub.md`

- [ ] Conflict 1 (around line 13)

  Old TEMP-PRODUCTION value:

  ````
    `feral`, `commoner`, `paragon` (NPC-only) and `ranger`, `arcane_trickster`
  ````

- [ ] Conflict 2 (around line 37)

  Old TEMP-PRODUCTION value:

  ````
    authored Spell data past it — the Bard runs to 6), all columns derived live:
  ````

- [ ] Conflict 3 (around line 46)

  Old TEMP-PRODUCTION value:

  ````
      progression, e.g. the Bard) — one column per tracked Spell Tier, giving
      the number of spells of that Tier known at each level. This is the same
      data character creation uses for the Bard's per-Tier spell picks. No
      counts are invented for other casters; they carry only a one-line
  ````

## `docs/project/compendium.md`

- [ ] Conflict 1 (around line 7)

  Old TEMP-PRODUCTION value:

  ````
  The page also carries **DM-only reference pages** sourced from `docs/website_design/` (see [DM-only Website Design pages](#dm-only-website-design-pages) below). Players never see these; the DM sees them in a separate nav group.
  
  ## Page layout
  ````

- [ ] Conflict 2 (around line 15)

  Old TEMP-PRODUCTION value:

  ````
  The DM additionally sees a **Website Design (DM)** nav group below the player entries (see [DM-only Website Design pages](#dm-only-website-design-pages)).
  
  Sub-views are addressed via `?view=<key>`. The global URL stays under `/compendium`; the global menu's `Compendium` link returns the viewer to the default sub-view (Glossary).
  ````

## `docs/project/menu_layout.md`

- [ ] Conflict 1 (around line 74)

  Old TEMP-PRODUCTION value:

  ````
  1. **Magical Tier** — pinned as the first nav entry, above the Glossary. A player-facing Explainer chapter (sourced from `docs/common/magical_tier/magical_tier_explainer.md`) introducing magic density and the Tier scale (0–6), magical saturation, and the six attributes.
  2. **Glossary** — the default landing pane for `/compendium` (visiting `/compendium` with no sub-view still lands here). The right pane renders the union of every glossary in `docs/common/` (`common_glossary.md`, `dice_resolution/dice_resolution_glossary.md`, `check_resolution/check_resolution_glossary.md`, `conditions/conditions_glossary.md`). Each source becomes its own group with the common glossary listed first; within a group, the source's `##` headings become subsections and each `**Term**: definition` paragraph becomes a definition-list entry.
  3. **Spells** — the Spell List (see `docs/common/ui/abilities_spell_list_stub.md`): a filterable table of every Spell, expanded into its individual Variants — a Tier-axis Spell shows one row per Tier (Heal → Heal Petty Wounds, Heal Lesser Wounds, …), an aspect-axis Spell one row per aspect (Elemental Dart → Fire / Acid / Electricity / Cold Dart). Rows are **sorted by Tier** (lowest first) with no Tier column. Filters: School / Tier / Skill. Casting Skills exclude the Universal Spell Casting Skills (Evocation). Clicking a spell name opens its description (`abilities_spell_detail_stub.md`); clicking its **School** opens the School's description (from `abilities_config.yaml` → Spell Schools) — both in the shared modal.
  4. **Classes** — the Class List (see `docs/common/ui/class_list_stub.md`): a card per **base** playable Class (every Class in `creatures_advancement.yaml` not flagged `npc_class: true` and not an archetype — so Ranger and Arcane Trickster are excluded), each showing a short summary. Clicking a card opens the Class's page in the shared modal, laid out like the Classes design document — Proficiencies (Armor / Weapons / Saving Throws), the Skills count, Aligned Skills and All Skills, a level progression table (Mana; the Aligned / Unaligned / Opposed proficiency-rate ranks; per-Tier Spells Known for a Class with an authored spell progression such as the Bard; and the Special Abilities per level, all derived live from the advancement config), and the Class Features with their descriptions. The one-line summary shows only on the list, never on the page.
  5. **Dice Resolution** — a player-facing chapter explaining how a single Roll works (Dice Count, TN, Bonuses/Penalties, Reroll/Nudge, DoIS, Roll Outcome). Sourced from `docs/common/dice_resolution/dice_resolution_explainer.md` and rendered through kramdown. Embedded Mermaid (```` ```mermaid ```` fenced blocks) and inline `.die` spans render the resolution-pipeline diagram and dice examples respectively.
  ````

- [ ] Conflict 2 (around line 81)

  Old TEMP-PRODUCTION value:

  ````
  Below the player entries, the **DM sees an extra `Website Design (DM)` nav group** of DM-only reference pages sourced from `docs/website_design/` and registered in `lib/design_docs.rb` (currently `Combat`, `Action Builder`, `Combat — Interfaces`, and `Combat — Test Data`). These document how a stub is implemented, what it relies on, and its dummy data. Players never see the group, and a player who requests one of these `?view=` keys is bounced to the Glossary (the "page did not exist" rule). See [compendium.md](compendium.md) for the registry and the hidden-directive rendering.
  
  The layout follows the same convention as the Status page (highlighted active entry, sub-views addressed by an implementation-chosen mechanism, global URL stays under `/compendium`). The Mermaid client-side renderer is loaded only on pages that contain a Mermaid block.
  
  The Compendium's player entries are visible to both DMs and players; the `Website Design (DM)` group is DM-only.
  ````

## `lib/character_creation.rb`

- [ ] Conflict 1 (around line 213)

  Old TEMP-PRODUCTION value:

  ````
      when 'points'
        { mode: 'points', budget: eval_budget(sel['budget']),
          spells: spell_pool(sel['filter'], cost_expr: sel['cost']) }
  ````

- [ ] Conflict 2 (around line 353)

  Old TEMP-PRODUCTION value:

  ````
      when 'count', 'points', 'tiered_count'
  ````

## `lib/class_list.rb`

- [ ] Conflict 1 (around line 22)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 93)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 3 (around line 110)

  Old TEMP-PRODUCTION value:

  ````
    # Per-Class Compendium content (armor / weapons / summary). An archetype with
    # no entry of its own inherits its parent's.
    def content_for(key)
      content[key.to_s] || content[parent_key(key).to_s] || {}
  ````

- [ ] Conflict 4 (around line 178)

  Old TEMP-PRODUCTION value:

  ````
    # The Spell Tiers a Class tracks in its progression table (e.g. [0, 1, 2]
    # for the Bard), or nil when the Class has no per-Tier Spell progression.
  ````

- [ ] Conflict 5 (around line 187)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 6 (around line 199)

  Old TEMP-PRODUCTION value:

  ````
    # Tier. The rate values come straight from the game's own rate formulas
  ````

- [ ] Conflict 7 (around line 209)

  Old TEMP-PRODUCTION value:

  ````
      table_levels(sp).map do |lvl|
  ````

- [ ] Conflict 8 (around line 223)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 9 (around line 240)

  Old TEMP-PRODUCTION value:

  ````
    # progression beyond it (the Bard's runs to 6).
    def table_levels(tiered)
      max = 5
      by_lv = tiered && tiered['by_level']
      max = [max, by_lv.keys.map(&:to_i).max || max].max if by_lv.is_a?(Hash)
  ````

- [ ] Conflict 10 (around line 258)

  Old TEMP-PRODUCTION value:

  ````
      filter = sel['filter'].to_s
      scope  = (filter.empty? || filter == 'any') ? 'any spell' : "#{titleize(filter)} spells"
      case sel['mode'].to_s
      when 'count'  then "Learns #{scope}."
      when 'points' then "Spends a per-level point pool on #{scope}."
      when 'domain' then 'Prepares spells from the chosen deity domains.'
  ````

- [ ] Conflict 11 (around line 278)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 12 (around line 290)

  Old TEMP-PRODUCTION value:

  ````
      'performance_feat'   => 'Magical Performance Feat',
  ````

- [ ] Conflict 13 (around line 336)

  Old TEMP-PRODUCTION value:

  ````
    # empty instance slot, e.g. craft_ → "Craft ()"; others Title Case.
    def skill_label(key)
      k = key.to_s
      k.end_with?('_') ? "#{titleize(k.chomp('_'))} ()" : titleize(k)
    end
  
  ````

## `lib/conditions/instance.rb`

- [ ] Conflict 1 (around line 502)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 525)

  Old TEMP-PRODUCTION value:

  ````
      # ===== Regenerate (per turn) =====
      # Each turn, Regeneration mends `minor_amount` Minor hit-point damage
      # (the Creature's Tier, so faster, higher-Tier creatures — which take
      # multiple turns per round — heal more) plus 1 Moderate. Each Severity
      # heals only its own counter (no cascade, no Minor↔Moderate conversion).
      # Major damage is left to the hourly Regeneration. Suppressed entirely
      # while the Creature carries unhealed acid or fire damage.
      def regenerate_turn(minor_amount)
        return { regenerated: false, blocked: true } if regeneration_blocked?
  
        minor    = heal_severity(:minor, [minor_amount.to_i, 0].max)
        moderate = heal_severity(:moderate, 1)
  ````

- [ ] Conflict 3 (around line 559)

  Old TEMP-PRODUCTION value:

  ````
      def regenerate_hourly_majors(now_round, rounds_per_hour)
        rounds_per_hour = rounds_per_hour.to_i
        return { healed_major: 0 } if rounds_per_hour <= 0 || now_round.nil?
  
        @state.regen_major_round ||= now_round + rounds_per_hour
  ````

## `lib/conditions/state.rb`

- [ ] Conflict 1 (around line 8)

  Old TEMP-PRODUCTION value:

  ````
                    :elemental_wound, :regen_major_round,
                    :afflictions, :effects, :named_effect_mechanics
  ````

- [ ] Conflict 2 (around line 22)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 3 (around line 37)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 4 (around line 58)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 5 (around line 83)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `lib/design_docs.rb`

- [ ] Conflict 1 (around line 1)

  Old TEMP-PRODUCTION value:

  ````
  require 'kramdown'
  require 'kramdown-parser-gfm'
  require 'explainer_docs'
  
  # DM-only "website design" reference docs surfaced in the Compendium.
  #
  # Unlike the player-facing Explainer chapters (docs/common/**), these live
  # under docs/website_design/** and are visible only to the DM (see
  # docs/project/compendium.md). Each entry here is one DM-only left-nav item.
  ````

- [ ] Conflict 2 (around line 15)

  Old TEMP-PRODUCTION value:

  ````
  # Mermaid diagrams are handled exactly as in ExplainerDocs.
  ````

- [ ] Conflict 3 (around line 50)

  Old TEMP-PRODUCTION value:

  ````
      md = strip_directives(File.read(src[:path], encoding: 'UTF-8'))
      html = Kramdown::Document.new(md, input: 'GFM', hard_wrap: false).to_html
  
      # Reuse the Explainer mermaid post-process so a diagram renders the same
      # way on a DM design page as on a player-facing chapter.
      ExplainerDocs.rewrite_mermaid_blocks(html)
  ````

## `lib/encounter/state.rb`

- [ ] Conflict 1 (around line 1047)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 2 (around line 2017)

  Old TEMP-PRODUCTION value:

  ````
        regeneration = apply_round_regeneration(c[:creature_id], round)
        persist!
        { cleared: cleared, regeneration: regeneration }
      end
  
      # If the Combatant's Creature has the Regeneration ability, mend damage
      # at the start of its turn: Tier Minor plus 1 Moderate (so faster,
      # higher-Tier creatures with multiple turns per round heal more), plus 1
      # Major for every whole hour of game time that has elapsed. All are
      # suppressed while the Creature carries unhealed acid/fire damage. Also
      # stamps the visible `regenerating` Condition. Returns the summary, or
      # nil when the Creature does not regenerate.
  ````

- [ ] Conflict 3 (around line 2122)

  Old TEMP-PRODUCTION value:

  ````
        turn = inst.regenerate_turn(tier)
  ````

## `lib/routes/chronicle.rb`

- [ ] Conflict 1 (around line 14)

  Old TEMP-PRODUCTION value:

  ````
    # see Conditions#regenerate_hourly_majors.
    def advance_regeneration_to(abs_round)
      rounds_per_hour = Timekeeping.rounds_per_day / 24
      Creatures::Dataset.all.each_value do |rec|
        acc = (Creatures.lookup(rec[:id]) rescue nil) or next
        next unless acc.respond_to?(:has_ability) && acc.has_ability('regeneration')
        Conditions.store.instance_for(rec[:id]).regenerate_hourly_majors(abs_round, rounds_per_hour)
      end
      Conditions.store.persist!
    end
  
    def viewer_role
      dm_view? ? :dm : :player
  ````

## `lib/routes/compendium.rb`

- [ ] Conflict 1 (around line 1)

  Old TEMP-PRODUCTION value:

  ````
  # Player-facing views: the Glossary, the Spell and Class lists, plus every
  # Explainer chapter. The DM additionally sees the DM-only "website design"
  # pages (DesignDocs).
  COMPENDIUM_PLAYER_VIEWS = (['glossary', 'spells', 'classes'] + ExplainerDocs.keys).freeze
  ````

- [ ] Conflict 2 (around line 14)

  Old TEMP-PRODUCTION value:

  ````
    # DesignDocs are DM-only. A player (or the DM viewing as a player) who
    # requests one of their keys is treated as if the page did not exist and
    # falls back to the default Glossary view.
    allowed = COMPENDIUM_PLAYER_VIEWS + (dm_view? ? DesignDocs.keys : [])
    @view = allowed.include?(params[:view]) ? params[:view] : 'glossary'
  
    if @view == 'glossary'
      @glossary_html = GlossaryDocs.render
    elsif @view == 'spells'
      @spells_list   = SpellList.rows
      @spell_schools = @spells_list.map { |r| r[:school] }.reject(&:empty?).uniq.sort
      @spell_skills  = @spells_list.flat_map { |r| r[:skills] }.uniq.sort
    elsif @view == 'classes'
      @classes_list = ClassList.rows
    elsif DesignDocs.keys.include?(@view)
      @explainer_html  = DesignDocs.render(@view)
      @explainer_title = DesignDocs.title_for(@view)
    else
      @explainer_html  = ExplainerDocs.render(@view)
      @explainer_title = ExplainerDocs.title_for(@view)
  ````

## `lib/routes/inventory.rb`

- [ ] Conflict 1 (around line 282)

  Old TEMP-PRODUCTION value:

  ````
    if dm_view?
  ````

## `lib/routes/store.rb`

- [ ] Conflict 1 (around line 169)

  Old TEMP-PRODUCTION value:

  ````
    # Visibility:
    #   Enemies — hidden from players; the DM sees them all (unchanged).
    #   NPCs    — hidden from players entirely (only the DM may pick an NPC
    #             recipient), and the DM sees only NPCs that are active in the
    #             current Scene (their Chronicle Creature Reference is active).
    #             Inactive NPCs are dropped from the roster for everyone.
    #   PCs     — always shown.
    def provision_roster(viewer)
      active_npcs = LiveRoster.scene_active_creature_ids
      roster = Creatures.list.filter_map do |(id, name)|
        a     = Creatures.lookup(id)
        group = a&.group.to_s
        next if viewer == :player && group == 'enemy'
        if group == 'npc'
          next if viewer == :player            # players never see NPC recipients
          next unless active_npcs.include?(id)  # DM: only Scene-active NPCs
        end
  ````

## `public/js/ui/characterCreation.js`

- [ ] Conflict 1 (around line 248)

  Old TEMP-PRODUCTION value:

  ````
      if (sel.mode === 'points') return this.spellSpent() <= sel.budget;
      if (sel.mode === 'tiered_count') {
        const counts = this.countByTier();
        return Object.keys(sel.tier_caps).every((t) => (counts[t] || 0) <= sel.tier_caps[t]);
      }
  ````

- [ ] Conflict 2 (around line 521)

  Old TEMP-PRODUCTION value:

  ````
          else if (sel.mode === 'points') label = 'Spells: ' + sel.budget + ' points';
  ````

- [ ] Conflict 3 (around line 806)

  Old TEMP-PRODUCTION value:

  ````
      }
      counter.appendChild(el('span', { class: 'cc-counter-label', text: sel.mode === 'points' ? 'Points spent' : 'Spells known' }));
      if (sel.mode === 'points') {
        const spent = this.spellSpent();
        const remaining = sel.budget - spent;
        counter.appendChild(el('span', { class: 'cc-counter-value' + (spent > sel.budget ? ' cc-over' : ''), text: fmtNum(spent) + ' / ' + sel.budget }));
        boxes.forEach((b) => { b.disabled = !b.checked && b._spell.cost > remaining; });
      } else {
        const picked = this.checkedSpells().length;
        counter.appendChild(el('span', { class: 'cc-counter-value' + (picked > sel.budget ? ' cc-over' : ''), text: picked + ' / ' + sel.budget }));
        const full = picked >= sel.budget;
        boxes.forEach((b) => { b.disabled = full && !b.checked; });
  ````

## `public/style.css`

- [ ] Conflict 1 (around line 5283)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `spec/character_creation/character_creation_spec.rb`

- [ ] Conflict 1 (around line 82)

  Old TEMP-PRODUCTION value:

  ````
        expect(sel[:mode]).to eq('count')
        expect(sel[:budget]).to eq(4)
      end
  
      it 'gives Bards a per-Tier Performance spell allotment (4 Tier-0, 2 Tier-1 at level 1)' do
        sel = by_key['bard'][:spell_selection]
        expect(sel[:mode]).to eq('tiered_count')
        expect(sel[:tier_caps]).to eq(0 => 4, 1 => 2, 2 => 0)
  ````

- [ ] Conflict 2 (around line 117)

  Old TEMP-PRODUCTION value:

  ````
        expect(by_key).not_to have_key('commoner')  # npc_class
  ````

## `spec/classes_compendium_spec.rb`

- [ ] Conflict 1 (around line 22)

  Old TEMP-PRODUCTION value:

  ````
        expect(keys).to include('barbarian', 'bard', 'cleric', 'druid', 'fighter', 'rogue', 'wizard', 'sorcerer', 'monk')
        expect(keys).not_to include('ranger', 'arcane_trickster') # archetypes
        expect(keys).not_to include('warrior', 'feral', 'commoner', 'paragon') # npc_class
  ````

- [ ] Conflict 2 (around line 81)

  Old TEMP-PRODUCTION value:

  ````
      it 'wires the Bloodrager spells like the Bard (per-Tier, from level 3)' do
  ````

- [ ] Conflict 3 (around line 103)

  Old TEMP-PRODUCTION value:

  ````
      it 'shows the Arcane Trickster per-Tier spells from level 3' do
        by_level = ClassList.detail('arcane_trickster')[:progression].to_h { |r| [r[:level], r[:spells_by_tier]] }
        expect(by_level[2]).to eq([0, 0])
        expect(by_level[3]).to eq([3, 3])
        expect(by_level[4]).to eq([4, 3])
        expect(by_level[5]).to eq([4, 4])
  ````

- [ ] Conflict 4 (around line 135)

  Old TEMP-PRODUCTION value:

  ````
        expect(f['improved_healing'][:description]).to include('magical saturation')
  ````

- [ ] Conflict 5 (around line 189)

  Old TEMP-PRODUCTION value:

  ````
      it 'shows the bard spells-known-per-Tier progression (levels 1-6)' do
        bard = ClassList.detail('bard')
        expect(bard[:spell_tiers]).to eq([0, 1, 2])
        expect(bard[:progression].map { |r| r[:level] }).to eq([1, 2, 3, 4, 5, 6])
        by_level = bard[:progression].map { |r| r[:spells_by_tier] }
        expect(by_level).to eq([[4, 2, 0], [5, 3, 0], [6, 4, 0], [6, 5, 0], [6, 6, 0], [6, 6, 2]])
  ````

- [ ] Conflict 6 (around line 215)

  Old TEMP-PRODUCTION value:

  ````
      it 'uses the corrected Rage description (no con/2 formula text)' do
        rage = ClassList.detail('barbarian')[:features]
                        .flat_map { |g| g[:abilities] }.find { |a| a[:key] == 'rage' }
        expect(rage[:description]).to include('10 turns plus an additional turn per class level')
  ````

## `spec/compendium/dm_design_docs_spec.rb`

- [ ] Conflict 1 (around line 6)

  Old TEMP-PRODUCTION value:

  ````
  # (DesignDocs) as extra left-nav entries. Players never see them, and a
  # player who requests one of their ?view= keys is bounced to the Glossary.
  ````

- [ ] Conflict 2 (around line 17)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 3 (around line 29)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 4 (around line 81)

  Old TEMP-PRODUCTION value:

  ````
    describe 'as a player' do
      before { as_player }
  
      it 'never shows the DM-only nav group' do
        expect(visit('/compendium').body).not_to include('Website Design (DM)')
      end
  
      it 'bounces a DM-only ?view= key to the default Glossary' do
        body = visit('/compendium?view=combat').body
        expect(body).to include('<h1>Glossary</h1>')
        expect(body).not_to include('Combat Encounter Stub')
      end
    end
  
    describe 'as the DM viewing as a player' do
      it 'hides the DM-only entries for the duration of the override' do
        as_dm
        allow_any_instance_of(Sinatra::Application)
          .to receive(:viewing_as_player?).and_return(true)
        allow_any_instance_of(Sinatra::Application)
          .to receive(:dm_view?).and_return(false)
  
        expect(visit('/compendium').body).not_to include('Website Design (DM)')
        expect(visit('/compendium?view=combat').body).to include('<h1>Glossary</h1>')
  ````

## `spec/conditions/regeneration_spec.rb`

- [ ] Conflict 1 (around line 3)

  Old TEMP-PRODUCTION value:

  ````
      it 'mends Tier Minor plus 1 Moderate each turn (each Severity on its own counter)' do
        inst = build_instance(state: build_state(hp_damage: { minor: 5, moderate: 3 }))
        result = inst.regenerate_turn(2) # Tier 2 → 2 Minor
        expect(result).to eq(regenerated: true, healed: { minor: 2, moderate: 1 })
        expect(inst.state.hp_damage[:minor]).to eq(3)
        expect(inst.state.hp_damage[:moderate]).to eq(2)
  ````

- [ ] Conflict 2 (around line 13)

  Old TEMP-PRODUCTION value:

  ````
        inst.regenerate_turn(3) # heals only the 1 Minor present, plus the 1 Moderate
        expect(inst.state.hp_damage).to be_empty
      end
  
      it 'a Tier-0 regenerator mends no Minor but still mends 1 Moderate' do
        inst = build_instance(state: build_state(hp_damage: { minor: 2, moderate: 2 }))
        expect(inst.regenerate_turn(0)).to eq(regenerated: true, healed: { minor: 0, moderate: 1 })
        expect(inst.state.hp_damage[:minor]).to eq(2)
        expect(inst.state.hp_damage[:moderate]).to eq(1)
  ````

- [ ] Conflict 3 (around line 49)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 4 (around line 116)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `spec/creatures/archetype_resolution_spec.rb`

- [ ] Conflict 1 (around line 29)

  Old TEMP-PRODUCTION value:

  ````
      expect(cls['ability_progression']['3']).to eq(
        %w[arcane_spellcasting combat_trickery mage_hand_legerdemain]
      )
  ````

## `spec/encounter/spiritual_weapon_cast_flow_spec.rb`

- [ ] Conflict 1 (around line 266)

  Old TEMP-PRODUCTION value:

  ````
    it 'never asks for a dice count — the strike auto-rolls its full Reservoir' do
      conjure!(dice: 5)
      get "/encounter/active_spells_builder?attacker_id=#{@caster[:id]}&strike_index=0"
      blob = builder_blob(last_response.body)
      action = blob['steps'].find { |s| s['key'] == 'action' }
      # A single forced (auto) option the builder applies without a button, set
      # to the whole Reservoir — no 2..N dice choices, no header quick-picks.
      interactive = (action['options'] || []).reject { |o| o['kind'] == 'info' }
      expect(interactive.length).to eq(1)
      expect(interactive.first['auto']).to be(true)
      expect(interactive.first['value']).to eq('spiritual_weapon|5')
      expect(action['header_options'] || []).to be_empty
  ````

- [ ] Conflict 2 (around line 282)

  Old TEMP-PRODUCTION value:

  ````
      # rides the roll, and every Spell adds Guidance equal to its Tier (2 here).
  ````

- [ ] Conflict 3 (around line 292)

  Old TEMP-PRODUCTION value:

  ````
      expect(bpl).to include(['Guidance', 2])    # equal to the Spell Tier
    end
  
    it 'resolves an Active Spells strike as a free attack that deals force damage' do
  ````

## `views/_class_detail.erb`

- [ ] Conflict 1 (around line 14)

  Old TEMP-PRODUCTION value:

  ````
    ord = ->(n) {
      n = n.to_i
      suffix = (11..13).cover?(n % 100) ? 'th' : { 1 => 'st', 2 => 'nd', 3 => 'rd' }.fetch(n % 10, 'th')
      "#{n}#{suffix}"
    }
    sign = ->(n) { n.to_i >= 0 ? "+#{n.to_i}" : n.to_i.to_s }
  ````

- [ ] Conflict 2 (around line 64)

  Old TEMP-PRODUCTION value:

  ````
                <th>Level</th><th>Mana</th><th>Aligned</th><th>Unaligned</th><th>Opposed</th><th>Special</th>
  ````

- [ ] Conflict 3 (around line 81)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

- [ ] Conflict 4 (around line 117)

  Old TEMP-PRODUCTION value:

  ````
          <p class="cs-class-archetypes-lead">On reaching level 3, a <%= esc.call(detail[:name]) %> must choose one of these archetypes:</p>
  ````

## `views/_class_list.erb`

- [ ] Conflict 1 (around line 15)

  Old TEMP-PRODUCTION value:

  ````
    <p class="lead">The playable classes of Crimson Steel. Click a class to read its full description.</p>
  ````

## `views/_creature_inventory_stub.erb`

- [ ] Conflict 1 (around line 152)

  Old TEMP-PRODUCTION value:

  ````
              <%# DM-only: permanently throw the item away (destructive). %>
              <% if dm_view? %>
                <form method="post" action="/inventory/sell_delete" class="inv-action"
                      onsubmit="return confirm('Permanently delete this from the sell pile?');">
                  <%= refs.call(row) %>
                  <%= qty_input.call(row) %>
                  <button type="submit" class="ce-btn ce-btn-delete">Delete</button>
                </form>
              <% end %>
  ````

## `views/_creature_minimal.erb`

- [ ] Conflict 1 (around line 383)

  Old TEMP-PRODUCTION value:

  ````
  (nothing — temp-main added this)
  ````

## `views/compendium.erb`

- [ ] Conflict 1 (around line 2)

  Old TEMP-PRODUCTION value:

  ````
    explainer_items = ExplainerDocs.keys.map do |key|
      { key: key, label: ExplainerDocs.title_for(key), href: "/compendium?view=#{key}" }
    end
    glossary_item = { key: 'glossary', label: 'Glossary', href: '/compendium?view=glossary' }
    spells_item   = { key: 'spells',   label: 'Spells',   href: '/compendium?view=spells' }
    classes_item  = { key: 'classes',  label: 'Classes',  href: '/compendium?view=classes' }
    # 'Magical Tier' is pinned as the first nav entry, above the Glossary;
    # the remaining Explainer chapters follow in declared order.
    pinned, rest = explainer_items.partition { |i| i[:key] == 'magical_tier' }
    nav_items = pinned + [glossary_item, spells_item, classes_item] + rest
  
    # DM-only "website design" reference pages. Players never see these, and a
    # player who requests one of their ?view= keys is bounced to the Glossary
    # by the route, so they only appear in the nav for the DM.
    design_items = dm_view? ? DesignDocs.keys.map do |key|
      { key: key, label: DesignDocs.title_for(key), href: "/compendium?view=#{key}" }
    end : []
  
    has_mermaid = @view != 'glossary' && @explainer_html&.include?('class="mermaid"')
  ````

- [ ] Conflict 2 (around line 13)

  Old TEMP-PRODUCTION value:

  ````
      </ul>
  
      <% unless design_items.empty? %>
        <p class="compendium-nav-group">Website Design (DM)</p>
        <ul>
          <% design_items.each do |item| %>
            <li class="<%= 'active' if @view == item[:key] %>">
              <a href="<%= item[:href] %>"><%= item[:label] %></a>
  ````

- [ ] Conflict 3 (around line 30)

  Old TEMP-PRODUCTION value:

  ````
      <% elsif @explainer_html %>
        <article class="explainer">
          <%= @explainer_html %>
        </article>
  ````

## Content that temp-main removed, which the merge had put back

Both branches carried the commits "Added class to glossary, added campaign
monsters" and "Cleaned up duplicates, added DM documentation page" (as
different commits with identical changes). `temp-main` later moved or removed
some of that content, and the merge re-added it as duplicates. These files
were reset to the `temp-main` version, so nothing from TEMP-PRODUCTION was
lost, but listed here in case any of it should come back:

- [ ] `docs/common/creatures/creatures_advancement.yaml` — duplicate `berserker`, `weretouched_barbarian` and `bloodrager` blocks (the second `bloodrager` hid its `casting_skill`).
- [ ] `docs/project/compendium.md` — "DM-only Website Design pages" section.
- [ ] `lib/routes/chronicle.rb` — `advance_regeneration_to` call in `post '/chronicle/set-time'` (regeneration ran twice when the clock moved).
- [ ] `public/js/ui/characterCreation.js` — duplicate `countByTier` / `tierCapList` methods.
- [ ] `spec/character_creation/character_creation_spec.rb` — Bard per-Tier Performance spell picks example.
- [ ] `spec/creatures/archetype_resolution_spec.rb` — Berserker "merge appends" example.
- [ ] `spec/store_recipient_and_sell_delete_spec.rb` — deleted on `temp-main`, removed here too.

## Known test failure

- [ ] `spec/pending_issues_spec.rb` ("reads the channel from config/release_channel") expects `development`; this branch keeps `production`, so it fails here by design.
