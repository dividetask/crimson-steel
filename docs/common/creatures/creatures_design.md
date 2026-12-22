@chapter 4 Characters

# Creatures — Design

@player
Every creature in the game, your character, the innkeeper and the ogre in the cave alike, is built from the same parts: a race, six attributes, and the abilities its race and classes give it. This chapter walks you through creating your character. NPCs and monsters may have different options and advance in a different way.

A new character has one level in one class and is tier 1.

@implementation
Owns the Creature record: identity, Race + Aspect, Classes + Levels + Trained Skills + per-Class Choices, Tier Override, Tier Attribute Advancements, Group, Tags. Computes Tier, Effective Attributes, Speed, ranks for any proficiency key, Granted Abilities, and aggregated `modifiers:` from those Abilities. Produces a Creature Accessor that other domains read through.

Sibling domains:

- **Proficiencies** consumes the Creature Accessor (`ranks_for`, `attribute_value`, `has_ability`, `level_for_ability`) to compute Prowess. Creatures does not compute Prowess itself.
- **Combat** receives a Creature Lookup Callback wired to *Look up Creature* and reads per-Combatant data through it.
- **Conditions** holds per-Creature mutable state (HP damage, Ability Damage, Effects, etc.). The Creatures record is the *baseline*; Conditions' state layers on top at the consuming domain. Death checks read Creatures' attribute scores and max HP through the Accessor.
- **Abilities** is the source of truth for what each Granted Ability does. Creatures hands ability names back to callers; mechanical detail is looked up through Abilities.
- **Equipment** does not appear in this design — equipment is associated with a Creature through Creature ID at the Equipment level, not stored on the Creature record.

## Races

@player
Your **race** is what you were born as. It gives you your **size**, your **speed** (how many feet you move with a move, Chapter 8), racial adjustments to your attributes, and inborn abilities. Dwarves, elves and gnomes each come in two kinds: you play a Hill Dwarf or a Mountain Dwarf, never simply a dwarf.

### Human

@player
*Humans are the most numerous people of the realm, found in every city, farmstead and caravan. Short-lived and restless, they make up for it with ambition, and are good at a little of everything.*

- Medium, speed {{creatures_race.yaml > humanoid > speed}} ft.
- +{{creatures_race.yaml > human > attribute_adjustments > all}} to every attribute.
- Bonus feat, one of:
  - any generic feat, another race’s racial feats included
  - {{feat_lists.yaml > Feat Lists > Human Bonus Feats > feats}}

### Dwarves

@player
*Dwarves are a stout, long-lived people of the hills and mountains, slow on their feet and hard to poison.*

- Medium, speed {{creatures_race.yaml > dwarf > speed}} ft.
- Dwarven feat, one of:
  - {{feat_lists.yaml > Feat Lists > Dwarven Feats > feats}}
- Poison resistance: {{modifier_abilities.yaml > poison_resistance > description}}
- Low-light vision: {{modifier_abilities.yaml > low_light_vision > description}}
- Choose one dwarven subrace: hill or mountain.

**Hill Dwarf**

*Hill dwarves live in the foothills among terraced farms and walled holdfasts. They are tough and patient, and trust old friends, old roads and their own judgement.*

- Dwarven traits: see above.
- +{{creatures_race.yaml > hill_dwarf > attribute_adjustments > con}} Constitution, +{{creatures_race.yaml > hill_dwarf > attribute_adjustments > wis}} Wisdom.

**Mountain Dwarf**

*Mountain dwarves carve their halls deep under the peaks and are known for their smiths and soldiers. They are broad and strong, slow to make up their minds and slower to change them.*

- Dwarven traits: see above.
- +{{creatures_race.yaml > mountain_dwarf > attribute_adjustments > str}} Strength, +{{creatures_race.yaml > mountain_dwarf > attribute_adjustments > con}} Constitution.

### Elves

@player
*Elves are a long-lived people of old cities and deep forests, and their minds are hard to bend with enchantment.*

- Medium, speed {{creatures_race.yaml > humanoid > speed}} ft.
- Elven feat, one of:
  - {{feat_lists.yaml > Feat Lists > Elven Feats > feats}}
- Enchantment resistance: {{modifier_abilities.yaml > enchantment_resistance > description}}
- Low-light vision: {{modifier_abilities.yaml > low_light_vision > description}}
- Elven weapons: you are proficient with {{creatures_race.yaml > elf > weapon_proficiencies}}.
- Choose one elven subrace: high or wood.

**High Elf**

*High elves keep the old cities and libraries of their people. Graceful and sharp-minded, many spend a century or more studying a single art.*

- Elven traits: see above.
- +{{creatures_race.yaml > high_elf > attribute_adjustments > dex}} Dexterity, +{{creatures_race.yaml > high_elf > attribute_adjustments > int}} Intelligence.

**Wood Elf**

*Wood elves live under the forest canopy, moving quickly and quietly through country no road reaches. They trust instinct over scholarship.*

- Elven traits: see above, but speed {{creatures_race.yaml > wood_elf > speed}} ft.
- +{{creatures_race.yaml > wood_elf > attribute_adjustments > dex}} Dexterity, +{{creatures_race.yaml > wood_elf > attribute_adjustments > wis}} Wisdom.

### Gnomes

@player
*Gnomes are small, curious folk, at home in hidden woods and in burrows full of workshops.*

- Small, speed {{creatures_race.yaml > gnome > speed}} ft.
- Gnomish feat, one of:
  - {{feat_lists.yaml > Feat Lists > Gnomish Feats > feats}}
- Low-light vision: {{modifier_abilities.yaml > low_light_vision > description}}
- Choose one gnomish subrace: forest or rock.

**Forest Gnome**

*Forest gnomes live hidden in deep woods, friends to small animals and fond of illusion and trickery. They are curious about everything and wary of strangers.*

- Gnomish traits: see above.
- +{{creatures_race.yaml > forest_gnome > attribute_adjustments > dex}} Dexterity, +{{creatures_race.yaml > forest_gnome > attribute_adjustments > int}} Intelligence.

**Rock Gnome**

*Rock gnomes are tinkerers and inventors who live in burrows full of workshops. They love clever devices, puzzles, and anyone who will listen to them explain one.*

- Gnomish traits: see above.
- +{{creatures_race.yaml > rock_gnome > attribute_adjustments > con}} Constitution, +{{creatures_race.yaml > rock_gnome > attribute_adjustments > int}} Intelligence.

### Halfling

@player
*Halflings are cheerful folk who live in tight-knit villages and travel with caravans. They are quick on their feet, easy to like, and braver than their size suggests.*

- Medium, speed {{creatures_race.yaml > halfling > speed}} ft.
- +{{creatures_race.yaml > halfling > attribute_adjustments > dex}} Dexterity, +{{creatures_race.yaml > halfling > attribute_adjustments > cha}} Charisma.
- Halfling feat, one of:
  - {{feat_lists.yaml > Feat Lists > Halfling Feats > feats}}

### Satyr

@player
*Satyrs are fey revellers with the legs of goats, drawn to music, wine and wild places. They rarely take anything too seriously.*

- Medium, speed {{creatures_race.yaml > satyr > speed}} ft.
- +{{creatures_race.yaml > satyr > attribute_adjustments > dex}} Dexterity, +{{creatures_race.yaml > satyr > attribute_adjustments > cha}} Charisma.
- Enchantment resistance: {{modifier_abilities.yaml > enchantment_resistance > description}}

## Classes

@player
Your **class** is your training. Each level you gain goes into a class, and the levels you hold in it are your **class level** in that class. Your class levels together are your **total class level**, which sets your tier.

Each class gives you:

- **Saves.** Two **good saves** advance at the aligned speed; the other four advance at the opposed speed.
- **Martial.** Your martial ranks advance at the class’s speed for martial.
- **Skills.** Its bonus skills, which add to your skill picks (Skills), the skills it advances at the aligned and the opposed speed, and any skill it requires you to train. The speeds are explained under Skill ranks.
- **Mana per level.** Mana added for each level you hold in the class (Mana).
- **Armor and weapons** you use without penalty (Chapter 7).
- **Spells**, for a casting class: its casting skill, and how it learns spells (Chapter 10).
- **Class features**, gained at the levels its table shows.

The class tables show the ranks you have at each class level in martial, in your good saves and in your poor saves. The Classes reference gives every class feature in full.

**Archetypes.** An **archetype** is a specialised form of a class, its **parent class**. When you reach class level {{Archetype Level}} in a class that has archetypes, you must choose one of them. All your levels in the class become levels in the archetype, and you take further levels there. An archetype keeps everything its parent class gives, adds its own features, and changes what it says it changes. You cannot hold a class and one of its archetypes, nor two archetypes of the same class.

## Barbarian

@player
A furious frontline warrior who channels rage into raw damage and staying power.

- **Good saves:** Strength and Constitution.
- **Martial:** aligned.
- **Skills:** {{creatures_advancement.yaml > Classes > barbarian > bonus_skills}} bonus skills. Aligned: {{creatures_advancement.yaml > Classes > barbarian > aligned_proficiencies}}. Opposed: {{creatures_advancement.yaml > Classes > barbarian > opposed_proficiencies}}. Every other skill is unaligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > barbarian > mana_per_level}}.
- **Armor:** light, medium, shields.
- **Weapons:** simple, martial.
- **Spells:** none.

{{chart: class table | class: barbarian | levels: 1-5}}

- **Rage.** Spend mana to rage for a number of turns. While raging you gain damage reduction, damage resilience and rage powers, all growing with your level. You are exhausted when it ends. You cannot rage while surprised or fatigued.
- **Fast Movement.** A +{{modifier_abilities.yaml > fast_movement > modifiers > 0 > add}} morale bonus to your speed.
- **Uncanny Dodge.** You can rage even when surprised, and you can always dodge, even when unaware or out of dice.
- **Primal Tenacity.** As a reaction, spend mana to raise your damage reduction against one attack.
- **Combat feat.** A feat slot for a combat or martial feat (Chapter 6).

### Archetypes

@player
**Berserker.** Gives up caution for fury. At level 3, **Reckless Attacks**: when you spend all your remaining combat pool on an attack, you add dice equal to your class level. At level 4, **Mindless Rage**: you cannot be charmed or frightened while raging, and such effects pause while you rage.

**Weretouched Barbarian.** Carries a beast’s blood. At level 3, **Lycanthropic Rage**: you gain two claws and a bite while raging, with a guidance bonus to their attacks. At level 5, **Lycanthropic Resistance**: your damage reduction rises, but silver weapons bypass your rage’s protection and hit you harder.

**Bloodrager.** Rage awakens innate magic. Martial advances at the unaligned speed, and mana per level is {{creatures_advancement.yaml > Classes > bloodrager > mana_per_level}}. At level 3, **Bloodrager Spellcasting**: you know a number of tier 0 and tier 1 arcane spells that grows with your level, and cast them while raging, with evocation.

## Bard

@player
A versatile performer whose songs inspire allies and whose magic sways the crowd.

- **Good saves:** Dexterity and Charisma.
- **Martial:** unaligned.
- **Skills:** {{creatures_advancement.yaml > Classes > bard > bonus_skills}} bonus skills. You must train one perform skill. Unaligned: {{creatures_advancement.yaml > Classes > bard > unaligned_proficiencies}}. Opposed: {{creatures_advancement.yaml > Classes > bard > opposed_proficiencies}}. Every other skill is aligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > bard > mana_per_level}}.
- **Armor:** light.
- **Weapons:** simple, hand crossbow, longsword, rapier, shortsword.
- **Spells:** you buy spells that use a perform skill with spell points, and cast them with a perform skill you have trained. You learn no advanced spells, and no spell above tier {{creatures_advancement.yaml > Classes > bard > spell_selection > tier_limit > max_tier}} before Bard level {{creatures_advancement.yaml > Classes > bard > spell_selection > tier_limit > below_level}}.

{{chart: class table | class: bard | levels: 1-5}}

- **Magical Performance.** Make a perform check to fill a pool of luck, a point for each success, until the start of your next turn. Only perform skills you trained as a Bard can be used, and no other class can advance them.
- **Bardic Spellcasting.** You cast your spells while keeping up a magical performance. Casting outside a performance takes twice as long.
- **Bardic Inspiration.** As a reaction, spend luck from your performance to reroll another creature’s failed dice.
- **Jack of All Trades.** In any skill you have no ranks in, except restricted magic, you act as if you had ranks equal to your class level ÷ {{Floor Ability Level Divisor}}.
- **Better Lucky Than Good.** Even while unaware, spend mana to make an attack or spell against you roll half its dice.
- **Performance feat.** A feat slot for Familiar, Social Spell, or School Specialization in enchantment or illusion.
- **Silver Tongue.** A +{{modifier_abilities.yaml > silver_tongue > modifiers > 0 > add}} competency (general) bonus on persuasion and deception, also when a performance stands in for them.
- **Unsettling Words.** As a reaction, spend luck from your performance to make another creature reroll its successes.
- **Versatile Performance.** Choose one perform skill. It can stand in for the two skills it covers: act for disguise and stealth; brass for intimidate and athletics; comedy for deception and larceny; dance for acrobatics and evocation; oratory for persuasion and sense motive; percussion for survival and intimidate; sing for deception and sense motive; string for persuasion and perception; ventriloquism for deception and stealth; woodwind for persuasion and handle animal. You may retrain a skill it covers for another.

### Archetypes

@player
**Scoundrel.** A bard who fights as well as performs. Martial advances at the aligned speed, and you add medium armor and martial weapons.

**Mountebank.** A silver-tongued charmer. At level 3, **Winning Smile**: outside combat, a creature willing to talk with you makes a Wisdom save or acts one step friendlier toward you for a while. It is not magic.

**Loremaster.** A keeper of lore. At level 3, **Bardic Knowledge**: bonuses on lore checks; and **Identify Weakness**: when you identify a monster with lore, every ally gains a bonus on attacks against it for the rest of the combat.

## Cleric

@player
A divine healer and warrior-priest who channels a deity’s domains in battle.

- **Good saves:** Wisdom and Charisma.
- **Martial:** unaligned.
- **Skills:** {{creatures_advancement.yaml > Classes > cleric > bonus_skills}} bonus skills. You must train invocation. Aligned: {{creatures_advancement.yaml > Classes > cleric > aligned_proficiencies}}. Opposed: {{creatures_advancement.yaml > Classes > cleric > opposed_proficiencies}}. Every other skill is unaligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > cleric > mana_per_level}}.
- **Armor:** light, medium, shields.
- **Weapons:** simple, and any weapon your deity grants.
- **Spells:** you choose a deity and domains, and pick spell series from them (Deity). You cast with invocation.

{{chart: class table | class: cleric | levels: 1-5}}

- **See Injury.** You see injuries, afflictions, magic toxicity and the life energy of creatures near you, the undead’s included. The range grows with your level.
- **Improved Healing.** Your healing spells and rituals cause less magic toxicity.
- **Domains.** Your deity, domains and spell series (Deity).
- **Sacred Rites.** You can draw a ritual for any invocation spell of your tier or lower without a ritual book (Chapter 10).
- **Casting Training.** A bonus on checks with your casting skill, growing every few levels.
- **Channel Divinity.** Abilities from your deity and your favoured domains (Deity).
- **Turn Undead.** Undead near you make a Wisdom save or become panicked.
- **Casting feat.** A feat slot for a magical or ritual magic feat (Chapter 6).
- **Your deity’s channel divinity**, at Cleric level {{Deity Channel Divinity Level}}, if your deity has one.
- **Destroy Undead.** Lower-tier undead that fail their save against your Turn Undead are destroyed.

### Archetypes

@player
**Mystic Theurge.** Studies arcane magic beside the divine. Every lore skill is aligned, and you lose medium armor. At level 3, **Mystic Theurgy**: you also learn arcane spells by arcane study, with half a Wizard’s points, counting every Cleric level, and cast them with arcana.

**Paladin.** A holy warrior. Martial advances at the aligned speed, athletics and intimidate are aligned, and you add heavy armor and martial weapons.

**Prophet.** Speaks for the gods. Perform (oratory) is aligned. At level 3, **Foretold**: each day you gain a pool of luck equal to your class level, and as a reaction spend a point to reroll a failed die on another creature’s roll.

**Inquisitor.** Hunts out heresy and lies. Intimidate, investigation and perception are aligned. At level 3, **Unflinching Gaze**: a creature that meets your gaze makes a Wisdom save or becomes guileless while you concentrate.

**Gravewarden.** Keeper of the dead and their rest. Perception is aligned. Its features are still to come.

## Druid

@player
A guardian of the wild who wields the full breadth of druidic magic.

- **Good saves:** Intelligence and Wisdom.
- **Martial:** unaligned.
- **Skills:** {{creatures_advancement.yaml > Classes > druid > bonus_skills}} bonus skills. You must train druidic. Aligned: {{creatures_advancement.yaml > Classes > druid > aligned_proficiencies}}. No skill is opposed. Every other skill is unaligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > druid > mana_per_level}}.
- **Armor:** light, non-metal medium armor, wooden shields.
- **Weapons:** simple.
- **Spells:** you know every druidic spell, and cast with druidic.

{{chart: class table | class: druid | levels: 1-5}}

- **Druidic Spellcasting.** You cast druidic spells, drawn from your bond with nature.
- **Casting Training.** A bonus on checks with your casting skill, growing every few levels.
- **Wild Kinship.** You bond with an animal at class levels 1, 2, 4, 8 and 16. Each animal gives you a +1 racial bonus to one attribute and a +1 racial bonus to one skill, and, if it is native to your favored terrain, its own perks. From your next bond on, you can shift into its form for 4 mana, taking its racial adjustments in place of your own. Shifting takes several turns at first and gets faster with each later bond. Changing back takes a full turn and costs nothing.
- **Favored Terrain.** Your first animal sets your favored terrain. An animal from any other terrain gives you no perks, and you can shift into it one bond later than usual.

### Archetypes

@player
**Ranger.** A druid of the hunt. Martial advances at the aligned speed, and endurance is aligned.

**Domain Druid.** A druid who serves one of the gods’ domains. You pick one Cleric domain: Light, Darkness, Life, Death, Chaos, Healing, Plague, Nature, Tempest, Travel, Strength, Harmony, Protection, Vengeance, Truth, Trickery, Madness or Ruin. Your mana per level is {{creatures_advancement.yaml > Classes > domain_druid > mana_per_level}}, and at class level 4 you gain an animal companion.

**Weredruid.** A druid who takes the beast’s shape. Martial advances at the aligned speed. At class level 4 you gain Hybrid Form: you can shift into a hybrid of humanoid and animal of any animal form you can already take.

## Fighter

@player
A disciplined master of arms who excels with any weapon and armor.

- **Good saves:** Strength and Constitution.
- **Martial:** aligned.
- **Skills:** {{creatures_advancement.yaml > Classes > fighter > bonus_skills}} bonus skills. Aligned: {{creatures_advancement.yaml > Classes > fighter > aligned_proficiencies}}. Opposed: {{creatures_advancement.yaml > Classes > fighter > opposed_proficiencies}}. Every other skill is unaligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > fighter > mana_per_level}}.
- **Armor:** all armor, shields.
- **Weapons:** simple, martial.
- **Spells:** none.

{{chart: class table | class: fighter | levels: 1-5}}

- **Weapon Training.** An attack bonus with one weapon category of your choice, growing every few levels.
- **Armor Training.** A bonus to damage reduction and damage resilience while you wear armor, growing every few levels.

The Fighter has no archetypes yet.

## Rogue

@player
A skilled infiltrator who strikes from the shadows and slips every trap.

- **Good saves:** Dexterity and Intelligence.
- **Martial:** unaligned.
- **Skills:** {{creatures_advancement.yaml > Classes > rogue > bonus_skills}} bonus skills. You must train perception. Unaligned: {{creatures_advancement.yaml > Classes > rogue > unaligned_proficiencies}}. Opposed: {{creatures_advancement.yaml > Classes > rogue > opposed_proficiencies}}. Every other skill is aligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > rogue > mana_per_level}}.
- **Armor:** light.
- **Weapons:** simple, hand crossbow, longsword, rapier, shortsword.
- **Spells:** none.

{{chart: class table | class: rogue | levels: 1-5}}

- **Trapfinding.** You sense the magical auras of traps and illusions, and gain a bonus on perception against them that grows with your level.
- **Sneak Attack.** Bonus damage with weapon attacks against flat-footed creatures nearby, growing with your level. By needing one more net success to hit, you can also make the target bleed or slow it.
- **Thieves’ Cant.** You can hide messages in ordinary talk and read the signs thieves leave.
- **Danger Sense.** As a reaction when you take damage, even while unaware, spend mana for a luck bonus to your damage resilience.

### Archetypes

@player
**Arcane Trickster.** Studies illusion and enchantment. Arcana is unaligned instead of opposed, and mana per level is {{creatures_advancement.yaml > Classes > arcane_trickster > mana_per_level}}. At level 3, **Combat Trickery**: you learn arcane spells of the enchantment school and the illusion subschool, and a few others, by arcane study, and cast them with arcana; and **Mage Hand Legerdemain**: your mage hand can be invisible, reach into an unwilling creature’s space, and use your Dexterity and ranks.

**Poisoner.** Brews poisons and lands them where they hurt most. At level 3, **Precise Poisoner**: a sneak attack with a poisoned attack can make the poison stronger; and **Poison Crafter**: you can brew simple poisons for your own use.

## Sorcerer

@player
An innate arcane caster whose power flows from bloodline, not books.

- **Good saves:** Constitution and Charisma.
- **Martial:** opposed.
- **Skills:** {{creatures_advancement.yaml > Classes > sorcerer > bonus_skills}} bonus skills. You must train evocation. Aligned: {{creatures_advancement.yaml > Classes > sorcerer > aligned_proficiencies}}. Opposed: {{creatures_advancement.yaml > Classes > sorcerer > opposed_proficiencies}}. Every other skill is unaligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > sorcerer > mana_per_level}}.
- **Armor:** none.
- **Weapons:** simple.
- **Spells:** you buy arcane spells, advanced ones included, with spell points, and cast them with evocation.

{{chart: class table | class: sorcerer | levels: 1-5}}

- **Arcane Spellcasting.** You cast the spells you know without a ritual circle.

The Sorcerer has no archetypes yet.

## Wizard

@player
A scholarly arcanist commanding the widest spellbook through relentless study.

- **Good saves:** Intelligence and Wisdom.
- **Martial:** opposed.
- **Skills:** {{creatures_advancement.yaml > Classes > wizard > bonus_skills}} bonus skills. You must train arcana. Aligned: {{creatures_advancement.yaml > Classes > wizard > aligned_proficiencies}}. No skill is opposed. Every other skill is unaligned.
- **Mana per level:** {{creatures_advancement.yaml > Classes > wizard > mana_per_level}}.
- **Armor:** none.
- **Weapons:** simple.
- **Spells:** you learn arcane spells, advanced ones included, by arcane study, and cast them with arcana.

{{chart: class table | class: wizard | levels: 1-5}}

- **Arcane Study.** You cast the spells you have memorized without a ritual circle. Your arcane study points grow with your Intelligence and your class level (Chapter 10).
- **Casting Training.** A bonus on checks with your casting skill, growing every few levels.

The Wizard has no archetypes yet.

## Attributes

@player
Six **attributes** describe your body and mind. Each also has a save named for it, such as the Dexterity save (Chapter 3).

| Attribute | What it governs |
| --- | --- |
| Strength | Raw physical power: the damage of your weapon attacks, and athletics. |
| Dexterity | Agility and coordination: martial, which sets your attacks, parries and blocks; acrobatics, larceny and stealth. |
| Constitution | Physical fortitude: your hit points, and endurance. |
| Intelligence | Learning and reason: your skill picks, your base mana, and noticing the flaws in an illusion; arcana, lore, craft and other learned skills. |
| Wisdom | Awareness and intuition: your initiative and your combat pool (Chapter 8); perception, sense motive, healing, survival, invocation and druidic. |
| Charisma | Force of personality: how much magic toxicity you can safely hold (Chapter 9); persuasion, deception, intimidate, perform and evocation. |

Chapter 5 gives the attribute behind every skill.

### Buying attributes

@player
All six attributes start at {{character_creation.yaml > Player Attribute Allocation > starting_value}}. You have {{character_creation.yaml > Player Attribute Allocation > point_buy}} points to spend on them, and you must spend every one. Each score has a total price; a score below the start has a negative price, so lowering one attribute pays for raising another. No score may be bought below {{character_creation.yaml > Player Attribute Allocation > minimum}} or above {{character_creation.yaml > Player Attribute Allocation > maximum}}.

| Score | Total price |
| --- | --- |
| 7 | {{character_creation.yaml > Player Attribute Allocation > cost > 7}} |
| 8 | {{character_creation.yaml > Player Attribute Allocation > cost > 8}} |
| 9 | {{character_creation.yaml > Player Attribute Allocation > cost > 9}} |
| 10 | {{character_creation.yaml > Player Attribute Allocation > cost > 10}} |
| 11 | {{character_creation.yaml > Player Attribute Allocation > cost > 11}} |
| 12 | {{character_creation.yaml > Player Attribute Allocation > cost > 12}} |
| 13 | {{character_creation.yaml > Player Attribute Allocation > cost > 13}} |
| 14 | {{character_creation.yaml > Player Attribute Allocation > cost > 14}} |
| 15 | {{character_creation.yaml > Player Attribute Allocation > cost > 15}} |
| 16 | {{character_creation.yaml > Player Attribute Allocation > cost > 16}} |

*Example.* With 15 points, Strength 14 (9), Dexterity 12 (4), Constitution 12 (4), Intelligence 8 (−1), Wisdom 10 (1) and Charisma 7 (−2) spend exactly 15.

### Effective attributes

@player
The scores you buy are your **base attributes**. Wherever a rule names an attribute, it means your **effective attribute**: your base attribute plus any modifiers from race, tier, abilities or spell effects.

*Example.* A High Elf buys Intelligence 14. The race adds 2 and tier 1 adds 1: effective Intelligence 17.

## Skills

@player
Your **skill picks** are the number of skills you train: {{Skill Pick Formula}}, where *int* is your effective Intelligence and *bonus_skills* is your class’s bonus skills. You may train any skill; your class decides how fast each one advances. A skill your class requires counts against your skill picks.

Craft, game, lore, perform and profession are set skills: you train one member at a time, such as craft (smithing) or perform (sing) (Chapter 5).

On top of your skill picks, you may train {{character_creation.yaml > Optional Skill > count}} craft, game or profession skill for free.

*Example.* A character has an effective Intelligence of 9. A quarter of 9 (always rounded down) is 2, and a Fighter has 2 bonus skills, so the character trains 4 skills, plus optionally one free craft, game or profession. If a magic item raises the character’s Intelligence enough to give more skills, they are gained only after a week with the bonus.

## Feats

@player
Each character gains a number of feats: from your race, from your class, and one more for every {{Skill Ranks Per Feat}} ranks in a skill (Chapter 6).

## Deity

@player
A Cleric serves a **deity**. Each deity favours some **domains** and holds others **anathema**. At your first Cleric level, choose a deity and {{creatures_advancement.yaml > Classes > cleric > spell_selection > domains}} domains that are not anathema to it.

- You pick {{creatures_advancement.yaml > Classes > cleric > spell_selection > series_picks}} spell series. You must choose spells that list invocation as their skill or spells listed in one of the domains you picked. You know each series at every spell tier up to your own tier (Chapter 10).
- A chosen domain your deity favours gives you its **channel divinity**.
- At Cleric level {{Deity Channel Divinity Level}}, you also gain your deity’s own channel divinity.

| Deity | Favoured domains | Anathema | Deity-granted abilities |
| --- | --- | --- | --- |
| Karthak, the Conqueror | Strength, Glory, Chaos, War, Fire | Humility, Harmony, Despair, Knowledge, Cunning | Proficiency with the battleaxe; Karthak’s Resolve |
| Kesser | Hope, Chaos, Secrets, Greed | Wisdom, Order, Hearth, Truth, Knowledge | Kesser’s Gambit |

## Spells

@player
A casting class learns its spells in one of four ways. A spell comes in versions, one for each spell tier it exists at (Chapter 10). The Bard, Sorcerer and Wizard buy one version at a time with points, and a version costs more the higher its spell tier.

| Class | Points | Tier 0 | Tier 1 | Tier 2 | Tier 3 | Tier 4 | Tier 5 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bard | {{creatures_advancement.yaml > Classes > bard > spell_selection > budget}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 0}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 1}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 2}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 3}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 4}} | {{creatures_advancement.yaml > Classes > bard > spell_selection > costs > 5}} |
| Sorcerer | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > budget}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 0}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 1}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 2}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 3}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 4}} | {{creatures_advancement.yaml > Classes > sorcerer > spell_selection > costs > 5}} |
| Wizard | {{creatures_advancement.yaml > Classes > wizard > spell_selection > budget}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 0}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 1}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 2}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 3}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 4}} | {{creatures_advancement.yaml > Classes > wizard > spell_selection > costs > 5}} |

In the formulas, *level* is your class level and *int* is your effective Intelligence. Divisions round down.

- **Spell points (Bard, Sorcerer).** You buy versions only when you gain a level, level 1 included, and you never forget them. Points you leave unspent wait for a later level. A version needs no lower version of its spell, and buying a higher version of a spell you hold replaces it for the difference in cost. A Bard buys perform spells, and below class level {{creatures_advancement.yaml > Classes > bard > spell_selection > tier_limit > below_level}} no version above spell tier {{creatures_advancement.yaml > Classes > bard > spell_selection > tier_limit > max_tier}}. A Sorcerer buys arcana spells, advanced spells included.
- **Arcane study (Wizard).** You buy your first versions at level 1. You may hold a version only if you hold every lower version of the same spell. After that you change them by study: a day of study forgets one version, learns one, or both, as long as what you hold still fits your points and no version is left without the lower versions it needs. A Wizard learns spells of any school cast with arcana, advanced spells included.
- **Spell series (Cleric).** You pick spell series rather than versions (Deity).
- **Everything (Druid).** You know every druidic spell, with nothing to pick.

No class learns a version above your own tier.

*Example.* A level 1 Wizard with an effective Intelligence of 17 has 8 (17 / 2, rounded down) + 1 + 5 = 14 points. A level 1 Sorcerer has 1 + 5 = 6 points, and a level 1 Bard has 0 (1 / 2, rounded down) + 4 = 4 points.

## Equipment

@player
Take one suit of armor, one shield, one melee weapon and one ranged weapon from the non-magical items your class is proficient with, or go without any of them (Chapter 7). A ranged weapon that uses ammunition comes with {{character_creation.yaml > Starting Gear > ammunition}} of it. A Bard also takes one instrument: a lute, drums, a flute or a harp.

Every new character also receives:

| Item | Quantity |
| --- | --- |
| Backpack | 1 |
| Pouch | 1 |
| Bedroll | 1 |
| Rations | {{character_creation.yaml > Starting Gear > everyone > 3 > quantity}} |
| Gold | {{character_creation.yaml > Starting Gear > everyone > 4 > quantity}} |

A Rogue also receives thieves’ tools; a Barbarian or a Fighter, a whetstone.

## Gaining a level

@player
The DM decides when you gain a level. Usually this comes at a milestone, such as defeating an especially powerful enemy (at least for your current level) or overcoming another important challenge. When you gain a level, your skills advance according to your class, and you may gain feats or class features. Some levels raise your tier, which raises your inherent bonus and may let you pick attributes to raise further (Tier).

Each time one of your skills reaches another {{Skill Ranks Per Feat}} ranks, you gain a feat of your choice for that skill (Chapter 6).

A level goes into a class you hold or a new one (Multiclassing). It may also bring:

- **An archetype**, when the class reaches class level {{Archetype Level}} (Classes).
- **New skills**, when a higher Intelligence raises your skill picks: each class you hold trains one new skill for each point. Only your own Intelligence counts here: your base attribute, race, tier and chosen bonuses, and a magic item you have worn for at least a week. Spells and other passing effects never count.
- **Spells**, as your class allows at its new level (Chapter 10).

Your total class level can reach {{Maximum Level}}.

### Multiclassing

@player
A level can go into a new class, which starts at class level 1. It cannot be an archetype, nor the parent class of an archetype you hold. The new class trains {{Multiclass Skill Pick Formula}} skills, worked out like your skill picks. They may be skills another of your classes trains, since each class adds its own ranks.

Each class keeps its own level, trained skills and spells. Ranks and mana add up across your classes. A class feature that grows with level reads the level of the class that gave it.

## Tier

@player
Player characters advance their tier at specific levels (Chapter 1). Each NPC may advance at a different rate.

Each tier increases the **inherent bonus** added to each of your attributes, and the inherent bonus added to each of your checks. Some tiers let you increase the inherent bonus for specific attributes, raising them beyond the others: these are your **chosen bonuses**. Each time this is offered, you can choose the same attributes as before or different ones. Each pick adds {{Per-Tier Inherent Chosen Bonus Amount}}. If you pick the same attribute twice at one tier, the second pick adds only {{Per-Tier Inherent Chosen Bonus Amount}} ÷ {{Repeated Chosen Bonus Divisor}}.

| Tier | Inherent bonus | Attribute picks on reaching it |
| --- | --- | --- |
| 0 | +{{Tier Minimum Inherent Bonus > 0}} | {{Tier Inherent Chosen Bonus Count > 0}} |
| 1 | +{{Tier Minimum Inherent Bonus > 1}} | {{Tier Inherent Chosen Bonus Count > 1}} |
| 2 | +{{Tier Minimum Inherent Bonus > 2}} | {{Tier Inherent Chosen Bonus Count > 2}} |
| 3 | +{{Tier Minimum Inherent Bonus > 3}} | {{Tier Inherent Chosen Bonus Count > 3}} |
| 4 | +{{Tier Minimum Inherent Bonus > 4}} | {{Tier Inherent Chosen Bonus Count > 4}} |
| 5 | +{{Tier Minimum Inherent Bonus > 5}} | {{Tier Inherent Chosen Bonus Count > 5}} |

*Example.* The High Elf above has Intelligence 17 at tier 1 (14 base + 2 racial + 1 inherent). At tier 2 the inherent bonus on every attribute is at least +2, one more than at tier 1. The elf puts one chosen bonus on Intelligence and the other on Wisdom, each +2, so both now have an inherent bonus of +4. Intelligence is 14 base + 2 racial + 4 inherent = 20. Had the elf put both chosen bonuses on Intelligence, the second would add only +1, for an inherent bonus of +5 and Intelligence 21.

### Hit points

@player
Your **maximum hit points** depend on your effective Constitution (*con*) and your tier alone, never on your level.

| Tier | Maximum hit points |
| --- | --- |
| 0 | {{creatures_advancement.yaml > HP Formula > 0}} |
| 1 | {{creatures_advancement.yaml > HP Formula > 1}} |
| 2 | {{creatures_advancement.yaml > HP Formula > 2}} |
| 3 | {{creatures_advancement.yaml > HP Formula > 3}} |
| 4 | {{creatures_advancement.yaml > HP Formula > 4}} |
| 5 | {{creatures_advancement.yaml > HP Formula > 5}} |

*Example.* A Mountain Dwarf bought Constitution 12. At tier 1 it is 12 + 2 + 1 = 15, for 15 hit points. At tier 2 the inherent bonus becomes +2: Constitution 16, and 32 hit points.

### Mana

@player
Your **maximum mana** is your **base mana**, from your effective Intelligence (*int*) and your tier, plus each class’s mana per level times your level in that class.

| Tier | Base mana |
| --- | --- |
| 0 | {{creatures_advancement.yaml > Mana Base Formula > 0}} |
| 1 | {{creatures_advancement.yaml > Mana Base Formula > 1}} |
| 2 | {{creatures_advancement.yaml > Mana Base Formula > 2}} |
| 3 | {{creatures_advancement.yaml > Mana Base Formula > 3}} |
| 4 | {{creatures_advancement.yaml > Mana Base Formula > 4}} |
| 5 | {{creatures_advancement.yaml > Mana Base Formula > 5}} |

*Example.* A tier 1 Wizard with effective Intelligence 17 has 8 base mana, plus 4 for one Wizard level: 12 mana.

## Skill ranks

@player
**Ranks** measure how much training you have in a specific skill or save. Your class levels give ranks at one of three speeds: **aligned**, **unaligned** and **opposed**. Aligned is for skills that suit your class, such as arcana for a Wizard, the Dexterity save for a Rogue, and martial for a Fighter. Opposed is for skills that do not suit your class, such as druidic for a Fighter or martial for a Wizard. Every other skill is unaligned. Each time you gain a level, your skills advance at the speed your class gives each one. Not every skill advances: only the skills you chose to train in that class, and martial and the six saves, which every class advances.

| Speed | Ranks at a class level |
| --- | --- |
| aligned | {{Proficiency Advancement Rates > Aligned}} |
| unaligned | {{Proficiency Advancement Rates > Unaligned}} |
| opposed | {{Proficiency Advancement Rates > Opposed}} |

With several classes, add the ranks each one gives.

*Example.* A Fighter 3 / Rogue 2 trained athletics in both classes. Both advance it at the aligned speed: 5 ranks from three Fighter levels and 3 from two Rogue levels, 8 in all. The Dexterity save is opposed for the Fighter (2 ranks) and aligned for the Rogue (3 ranks): 5 ranks. Martial is aligned for the Fighter (5 ranks) and unaligned for the Rogue (2 ranks): 7 ranks.

## Taking an Archetype

@implementation
An Archetype may add a second spell list to its parent's (the Mystic Theurge's arcane spells). It is bought as its own `spell_selection` would be, with every level the Creature holds in the Class, and kept apart from the parent's spells.

The second list is the Archetype's `arcane_selection` block (`creatures_advancement.yaml`), with its own `casting_skill`. Its picks are kept in the Class Entry's `choices['arcane_spellcasting']` and granted with source `class:<key>@arcane`; `Creatures::Advancement.spell_list('<key>@arcane')` reads the block, `class_of` gives back the Class. A level up asks it after the parent's spells (`extra_spells`), and so does taking the Archetype on a Spot Check.

## For the DM — NPCs and monsters

@implementation
Everything above applies unchanged to the Creatures you run. What differs is the setting up.

- **Tags set the pace.** Tag a Creature for what it is — hero, boss, noble, commoner, animal — and its levels become Tier on that list, so the same levels can mean a different Tier for a commoner than for a hero.
- **Or set the Tier outright** with a Tier Override, for a Creature whose power does not come from training.
- **NPC classes** exist only for your Creatures. They work like any other Class but are never offered to players.
- **Any Race** may be used, not only the playable ones. A beast is a Race whose natural weapons are among its racial abilities.
- **Hidden Tier.** You may keep a Creature's Tier secret; it still drives every number.
- **A quick monster** needs only a name, a Race and six Attributes — plus, if wanted, a Class and level, a Tier Override and a few trained Skills.

## For the DM — Templates and spawning

@implementation
Keep a Creature you expect to reuse as a **template**: a complete Creature that never enters play itself. When you need one, **spawn** a copy. Each copy is its own Creature with its own wounds and gear; copies are numbered so no two share a name, and are discarded once the fight and its looting are over.

A template may leave some facts open, to be rolled once for each copy:

- **Race** — a list of Races, each with a chance.
- **Class** — a list of Classes, each with a chance and a level; a cleric's entry may name pools from which its domains are drawn without repeats.
- **Trained Skills** — a list of candidates: shuffle it and train as many, from the top, as the copy's Skill Pick Budget allows.
- **Chosen bonuses** — picks drawn at random from a list of Attributes. The same Attribute may come up more than once, and a repeat within one Tier's picks gains the smaller amount, as it does for anyone.
- **Spells** — a **spell loadout**: the spells the copy always takes, then a weighted list it draws the rest from. A copy buys or picks them as a character of its Class and level would, and can never know more than such a character could. A cleric's loadout may also name its deity and the domains it favors.
- **Gear** — one table for the copy's weapons, armour and pocket change, another for what it drops when it falls (the Equipment chapter).

To roll on a list of chances, roll a percentage with two d{{Die Size}}s — tens and ones, reading a {{Die Size}} as zero and a double zero as one hundred — and read down the list, adding the chances as you go. The first entry whose running total reaches your roll is the result; the last entry takes whatever is left of the hundred.

## For the DM — Random encounter tables

@implementation
A **Random Encounter Table** builds a group of Creatures for you. Read its rows from top to bottom. Each row names templates and how many copies of each to spawn, and is one of these kinds:

- **Guaranteed** — it always happens.
- **Chance** — roll a percentage; it happens if the roll is no higher than its chance.
- **Weighted choice** — several results, each with a chance, rolled like the lists above; a roll past the last entry means nothing happens.

A row may be made conditional on an earlier row, and is skipped without rolling unless that row happened.

The number of copies is a plain number or a dice expression — so many dice of a stated size, plus or minus a fixed amount, such as two four-sided dice plus one — rolled when the row happens. A row may also give its copies a different name or a different table of drops. Nothing joins a fight until you put it there (the Combat chapter).

## Common types

### Creature Record

The on-disk shape persisted in the `creatures_data_*.example.{json,yaml}` files (and the consuming project's runtime equivalent). See the note at the end of this common type for the multi-file pattern.

| Field | Type | Default on load | Description |
|---|---|---|---|
| `id` | integer | required | Creature ID. Unique across the dataset. |
| `name` | string | required | Display name. |
| `player` | string or null | null | Name of the player running this Creature. Empty for Creatures the DM runs. Stored as metadata; Creatures does not interpret. |
| `group` | string | `""` | Group classification (`pc`, `npc`, `enemy`, etc.). |
| `tags` | list of string | `[]` | Free-form tags. Tags drive Tier auto-computation via `Tier Breakpoints` and may be referenced by other domains. |
| `race` | string | required | Key into `creatures_race.yaml`. Names a single Race entry. Multi-level inheritance is expressed through that entry's `parent:` chain — there is no separate `race_aspect` field. |
| `feats` | list of `{feat, grant, choice}` | `[]` | The Feats the Creature holds ([feats_design.md](../feats/feats_design.md)): the Feat, the Feat Grant whose Slot it spent, and its Feat Choice where it has one (a list where it chose several). A pick saved under the earlier `race_choices.elven_study` is read as the Elven Study Feat, and written back as one. |
| `attributes` | map of attribute key → integer | required | The six raw scores (`str`, `dex`, `con`, `int`, `wis`, `cha`). Every key is required; default zero is *not* assumed. |
| `tier` | integer or null | null | Tier Override. When non-null, *Get Tier* returns this verbatim and Tier Breakpoints are ignored. When null, Tier is auto-computed from Total Class Level against the breakpoint list selected by the Creature's `tags`. |
| `hide_tier` | boolean | false | Display-only flag. When true, the Creature's Tier is withheld from the rendered sheet (the real Tier is still stored and still drives HP/Mana/Toxicity and every other formula). For Creatures whose power level is meant to be hidden from players. |
| `advancement` | Advancement Block | `{}` | Holds the Creature's classes and tier attribute advancement picks. See *Advancement Block* below. |
| `loot_table` | string or null | null | Optional Loot Table ID (defined in Equipment). When set, Equipment's *Collect Combat Loot* rolls this table for the Creature on top of moving its Inventory. |
| `equipment_table` | string or null | null | Optional Equipment Loot Table ID rolled **once at spawn time** to generate the Creature's starting loadout — equipped gear, ammunition, and pocket change. Distinct from `loot_table` (death drops). The consuming project rolls it immediately after *Spawn Creature From Template* (see that entry point). |
| `spell_loadout` | string or null | null | Optional Spell Loadout ID (`spell_loadouts.yaml`) rolled **once at spawn time** into the spells of the spawn's caster Class Entry; see *Roll Spell Loadout*. The spawn does not keep the field. |
| `race_table` | list of `{race, chance}` | `[]` | Optional weighted race list rolled **once at spawn time** to choose the spawn's `race` (e.g. a Slaver that is 50% orc, else human/elf/dwarf). `chance` values are absolute and conventionally sum to 1; leftover probability falls through to the last entry. Every `race` must resolve in `creatures_race.yaml`. The template's own `race` field is the default shown before any spawn. *Spawn Creature From Template* resolves the table to a concrete `race` and clears it on the spawn. |
| `class_table` | list of `{class, chance, level?, skills?, choices?, domain_picks?}` | `[]` | Optional weighted class list rolled **once at spawn time** to choose the spawn's class (e.g. a Slaver that is 50% warrior, else fighter/cleric/rogue). The chosen entry **replaces** `advancement.classes` with a single Class Entry (`level` defaults to 1; `skills`/`choices` optional). `chance` semantics match `race_table`. Every `class` must resolve in `creatures_advancement.yaml`. The template's own `advancement.classes` is the default shown before any spawn. An optional `domain_picks` (list of `{count, from}`) rolls that many **distinct** Cleric domains from each pool (never repeating across draws) and writes them to the spawn's `choices.domains` — used to give a cleric spawn a randomized domain spread. |
| `skill_table` | list of skill keys | `[]` | Optional candidate skill list. At spawn the list is shuffled and the first **N** are assigned to the spawn's (single) class, where N is the Skill Pick Budget — `Skill Pick Formula` (`{{Skill Pick Formula}}`) evaluated against the spawn's resolved Effective Intelligence and the rolled class's `bonus_skills`. The count does **not** scale with Class Level (higher level advances the chosen skills, it does not grant more of them). Entries may be Set Instances (`perform_percussion`) but not bare Set Skill keys. |
| `tier_advancement_table` | `{count, from}` or null | null | Optional spec rolled **once at spawn time** to fill Tier Attribute Advancement: `count` picks, each chosen uniformly (repeats allowed) from the `from` attribute list, appended to `tier_attribute_advancement`. Used to randomize a tiered creature's chosen attribute bonuses (e.g. a Tier-2 Lieutenant's two picks across Str/Con/Cha/Dex). |
| `metadata` | dict | `{}` | Caller-supplied free-form data. Creatures does not interpret. Used by consuming projects for portrait paths, custom flags, etc.: `creature_token` is the map token image, `portrait` the picture at the top of the sheet (both web paths). |

`mana_spent`, `hp_damage`, equipped items, active Conditions, and similar runtime state are **not** stored on the Creature record — they live in Conditions, Equipment, and elsewhere, keyed by Creature ID.

The persisted dataset is split across multiple files using the pattern `creatures_data_<suffix>.example.{json,yaml}` — by project convention, one each for PCs (ids 1..99), enemies and templates (100..1999), and NPCs (2000+). The loader concatenates every matching file into one dataset; the `id` field must be unique across every file. Creatures itself is indifferent to which file a record lives in.

A campaign's own copy of a file (`data/creatures_data_<suffix>.yaml`) replaces the `.example` file of the same name. Once the campaign has any creature file of its own, every example file it still reads is copied into `data/` and the examples are not read again, so a later change to an example never reaches a running campaign. Should an example ever share an id with one of the campaign's own records (a Creature spawned there first), the campaign's record wins and the example's is dropped, with a warning; two of the campaign's own files sharing an id is an error. A load that fails keeps nothing.

### Advancement Block

The `advancement` field of a Creature Record.

| Field | Type | Default | Description |
|---|---|---|---|
| `classes` | map of class key → Class Entry-or-int | `{}` | One key per Class the Creature has levels in. The value is either an integer (shorthand for `{ level: N }` with no trained skills and no choices) or a full Class Entry (see below). |
| `tier_attribute_advancement` | list of attribute keys | `[]` | Flat list of focused-bonus picks made at each Tier-Up, in order. The list is chunked by `Tier Inherent Chosen Bonus Count[tier]`: the first `count[2]` entries are Tier 2's picks, the next `count[3]` entries are Tier 3's picks, etc. A list shorter than the cumulative count up to the Creature's current Tier means the trailing Tiers' chosen bonuses simply don't apply (the Creature has forgone those picks). |

### Class Entry

The value under a key in `advancement.classes`.

| Field | Type | Default | Description |
|---|---|---|---|
| `level` | integer | required | Class Level (≥ 0). |
| `skills` | list of string | `[]` | Skill keys the Creature has chosen to train in this Class. Set Instances are valid (e.g. `perform_dance`); bare Set Skill keys (ending in `_`) are not. A key that is no Skill of the catalog is ignored, never read as another Skill; the same holds for a `class_table` entry's `skills` and for `skill_table`. |
| `choices` | dict | `{}` | Per-Class catalog choices. Free-form keys; the consuming Class entry interprets each one. Common keys include `versatile_performance: [<Perform suffix or key>, ...]` (the Perform Skill a Bard chose for Versatile Performance: `[sing]`), `spellcasting: [<spell_name>, ...]` (the spells chosen for the Class's Spellcasting-type ability — Bardic Spellcasting, Arcane Spellcasting, Druidic Spellcasting, or the Cleric's `domain` resolution), `deity: <name>` and `domains: [<name>, ...]` (Cleric — as many domains as the Class's `spell_selection.domains`; the legacy single `domain: <name>` is still accepted), Bard's Versatile Performance subject, etc. Creatures stores and round-trips the dict opaquely; spells listed under `choices.spellcasting` are surfaced as Granted Abilities by *Get Granted Abilities*. |

A bare integer in place of a Class Entry is shorthand: `fighter: 1` is equivalent to `fighter: { level: 1 }`.

### Race Entry (catalog)

The schema for entries in `creatures_race.yaml`. Looked up by the `race` key. Race entries form a chain via `parent:` — a child race inherits and extends its parent. A `race:` field on a Creature names a single (typically leaf) entry; *Look up Race* walks the chain to assemble the effective Race.

| Field | Type | Default | Description |
|---|---|---|---|
| `parent` | string or null | null | Key of the parent Race entry. The chain ends at an entry whose `parent` is null. |
| `size` | string | from parent (first-in-chain wins) | Creature size category (`small`, `medium`, etc.). |
| `speed` | integer | `Default Base Speed` config ({{Default Base Speed}}; first-in-chain wins) | Base speed in feet. |
| `attribute_adjustments` | map of attribute key → integer | `{}` | Adjustments to attributes contributed by this Race entry. `all: N` is shorthand for `+N` to every attribute and is mutually exclusive with per-attribute entries on the same entry. Adjustments accumulate down the chain (root + intermediate + leaf). |
| `attribute_substitution` | map of attribute key → attribute key | `{}` (first-in-chain wins) | An attribute the Race has no score in, mapped to the attribute used everywhere in its place. Undead: `{ con: cha }`. See *Attribute substitution*. |
| `abilities` | list of Race Ability Entry | `[]` | Race Granted Abilities. Concatenates down the chain with child-wins dedup on ability name. |
| `weapon_proficiencies` | list of string | `[]` | Weapons the Race is proficient with, as in a Class's list: a `proficiency` or one weapon's name. Concatenates down the chain. Elf: `[Longbow, Rapier]`. |

#### Race Ability Entry

| Field | Type | Default | Description |
|---|---|---|---|
| `name` | string | required (unless context entry) | Ability name. |
| `min_level` | integer | rolling default | Minimum Tier at which the ability becomes active. |

A bare `{ min_level: N }` (no `name`) entry inside `abilities` is a **context entry** — it becomes the rolling default `min_level` for following ability entries until the next context entry. Context entries are flattened at config-load time; the runtime catalog contains only resolved ability entries with explicit `min_level`.

#### Race Chain Walk

When resolving a Race key:

1. Start at the named entry.
2. Walk `parent` chain to the root, collecting entries in leaf-first order.
3. **Size and Speed**: take the first non-null value encountered (leaf wins).
4. **Attribute Adjustments**: accumulate per-attribute amounts across the entire chain.
5. **Abilities**: concatenate from root to leaf; when a leaf ability shares a `name` with an ancestor's, the leaf entry overrides the ancestor's (child wins).

### Class Catalog Entry

The schema for entries in `creatures_advancement.yaml`'s `Classes:` map. Looked up by class key.

| Field | Type | Default | Description |
|---|---|---|---|
| `parent_class` | string or null | null | When non-null, this Class is an **Archetype** of the named parent Class. See *Archetype* below. |
| `npc_class` | boolean | false | When true, this is an NPC/enemy-only Class (e.g. `warrior`, `serf`) excluded from the player-character class picker (*pc_class_keys*). Otherwise a normal Class in every mechanical respect. |
| `martial_advancement` | enum | required | One of `aligned`, `unaligned`, `opposed`. The rate at which each Class Level adds Martial ranks. (Martial is computed from this field, not from any proficiency list.) |
| `bonus_skills` | integer | 0 | Bonus Skill picks of the Class, read by the `Skill Pick Formula` and the `Multiclass Skill Pick Formula`. *Level Up* asks for the Skills those formulas count; nothing else enforces trained-skill counts. |
| `mana_per_level` | integer | 0 | Mana per Class Level contributed by this Class. Folds into Max Mana on top of the per-Tier `Mana Base Formula`. |
| `saves` | map | required | Save Attribute categorization. Has two sub-keys: `aligned` (the Save Attributes that advance at the fast `aligned` rate) and `opposed` (Save Attributes that advance at the slow `opposed` rate). A Save Attribute in **neither** list advances at the medium **`unaligned`** rate. The two lists must be disjoint. (Every shipped Class lists two Saves in `saves.aligned` and the other four in `saves.opposed`.) |
| `aligned_proficiencies` | list of string | none | Skills that advance at the `aligned` rate. Mutually exclusive with `unaligned_proficiencies` *at the top level of a non-Archetype Class*. Set Skill keys (ending `_`) are valid; any Set Instance whose prefix appears here is treated the same way. |
| `unaligned_proficiencies` | list of string | none | Inverse form. Skills that advance at the `unaligned` rate; every Skill *not* listed advances at the `aligned` rate. Use when most Skills are aligned (e.g. Bard). Mutually exclusive with `aligned_proficiencies` at the top level of a non-Archetype Class. |
| `opposed_proficiencies` | list of string | `[]` | Skills that advance at the `opposed` rate. Combines with either `aligned_proficiencies` or `unaligned_proficiencies`; takes precedence over the default for the Skills listed here. |
| `ability_progression` | map of integer (Class Level) → list of string | `{}` | Class Ability Progression. |
| `granted_spells` | list of Catalog Ability name | `[]` | Spells every Creature of this Class learns regardless of their `choices`. Choice-dependent spells live elsewhere: a Cleric's chosen domains grant no Spell, they add the series whose `domains` name them (`../abilities/spells.yaml`) to those the Cleric may pick (*Level Up*). |
| `casting_skill` | Skill key | none | The Skill the Class casts its own Spells with, whatever Skills a Spell lists. A bare Set Skill key (`perform_`) stands for any Skill of the set its caster has trained. Absent on a Class that casts nothing. See *Casting Skill*. |

A non-Archetype Class that declares neither `aligned_proficiencies` nor `unaligned_proficiencies` has no inclusion / exclusion declaration: every trained Skill advances at the `unaligned` rate unless it appears in `opposed_proficiencies`. Declaring both `aligned_proficiencies` and `unaligned_proficiencies` on a non-Archetype Class is a configuration error.

A Class entry that omits `mana_per_level` is treated as `mana_per_level: 0`.

### Archetype

A Class with a non-null `parent_class` is an **Archetype** of that parent. Archetypes do not extend their parent's skill / save / ability rules transparently the way Sub-Classes would — they form a separate progression that *replaces* the parent's at the Creature level.

Rules:

- A Creature cannot hold levels in both a Class and one of its Archetypes simultaneously. The validator rejects records that violate this rule.
- A Creature may multi-class across unrelated Classes (e.g. Rogue + Fighter), and may multi-class across an Archetype and any Class that is *not* its parent (e.g. Arcane Trickster + Fighter, Arcane Trickster + Cleric).
- An Archetype Class Entry inherits absent top-level fields from its parent: `martial_advancement`, `saves`, `bonus_skills`, `mana_per_level`, `granted_spells`, `spell_selection`, `casting_skill`, `aligned_proficiencies`, `unaligned_proficiencies`, `opposed_proficiencies`. When the Archetype declares one of those fields, it replaces the parent's.
- An Archetype's `ability_progression` extends the parent's: at each Class Level, the Archetype's list is appended to the parent's. The parent and Archetype must not name the same Ability at the same Level (validator rejects).
- For proficiency-list inheritance: the parent's lists are taken as the baseline, and the parent's form (inclusion or inverse) is kept. The Archetype's lists, if present, move each named Skill to that rate and out of the others: an `aligned_proficiencies` entry leaves `opposed_proficiencies` and, for an inverse-form parent, leaves `unaligned_proficiencies` (so it falls to the inverse-form default, Aligned) — it does *not* turn the parent into an inclusion-form Class; an `unaligned_proficiencies` entry leaves `opposed_proficiencies` and the Aligned set; an `opposed_proficiencies` entry joins `opposed_proficiencies` and leaves the Aligned set.

This means a Creature with `arcane_trickster: 4` (and no explicit rogue entry) gets the merged level-1 / level-2 progressions of both Rogue and Arcane Trickster at Class Level 1 and 2 respectively — the Archetype's level count is what drives the lookup, not the parent's.

A Creature takes an Archetype with a level, once its Class Entry has `Archetype Level` levels: see *Level Up* in Operations.

### Effective Attribute Map

The output of *Get Effective Attributes*. A map from attribute key to integer. Always carries every Attribute key the project defines, even when the Creature has no specific bonus on that attribute (the value is just the Base Attribute plus Per-Tier Inherent Bonus in that case).

### Aggregated Modifier Entry

| Field | Type | Description |
|---|---|---|
| `target` | string | Verbatim from the Modifier Entry returned by Abilities. |
| `type` | string | Bonus Type Name. |
| `descriptors` | list of string | Verbatim. |
| `amount` | signed integer | The result of evaluating the Modifier Entry's `add`. Formulas are resolved against `level` — the level the Ability is held at: the Class Level for a Class's Ability, the Tier for a Race's or a Feat's — and `tier`. |
| `source` | string | The Ability name the entry came from. |

The output of *Get Aggregated Modifiers* is a list of these entries. Per-Bonus-Type stacking is the consumer's responsibility — Creatures does not collapse entries.

### Random Encounter Table Entry

The schema for entries in `random_encounter_tables.yaml`. Looked up by table key (the YAML map key — typically a snake_case identifier like `slave_lords_caravan`).

| Field | Type | Default | Description |
|---|---|---|---|
| `name` | string | the table key | Display name. |
| `rolls` | list of Random Encounter Row | required | Rows evaluated in order at *Roll Random Encounter* time. |

### Random Encounter Row

Shares Equipment's Loot Roll Row shape — the same Guaranteed / Independent Chance / Weighted Choice / Gated Weighted Choice variants, the same `when` filter, the same `as` publishing of a Roll Variable. The only difference is the row payload: a Random Encounter Row produces a list of Spawn Refs instead of Item Stacks. A Roll Variable published by a Random Encounter Row may be referenced in later rows' `when` filters identically to Equipment's behavior.

### Spawn Ref

One instruction inside a Random Encounter Row payload. Each Spawn Ref expands into one or more new Creature records via *Spawn Creature From Template*.

| Field | Type | Default | Description |
|---|---|---|---|
| `template_id` | integer | required | Creature ID of an existing Creature record (typically tagged `enemy_template`) to clone. |
| `count` | string or integer | `1` | Number of spawns to produce. May be a dice expression (e.g. `2d4`) evaluated at roll time. |
| `name_override` | string | optional | Display name applied to every spawn produced by this Ref. When omitted, spawns inherit the template's `name`. |
| `loot_table` | string | optional | Loot Table ID stored on each spawn's Creature record, overriding the template's `loot_table`. |

## Public entry points

Function names are conceptual labels; implementations choose their own symbols. Where another domain's documentation cites a name (e.g. `creature_lookup` in Combat), the parenthetical here matches that name for traceability.

### Look up Creature (`creature_lookup`)

Inputs: Creature ID.

Behavior: Find the Creature record by ID. Construct a Creature Accessor wrapping it. Subsequent calls on the Accessor read fresh from the same record.

Returns: a Creature Accessor, or null when no Creature has that ID.

### List Creatures

Inputs: optional `group` filter (string), optional `tags` filter (list of string — entries must all be present).

Behavior: Walk every loaded Creature record and emit those that match.

Returns: a list of `(Creature ID, name)` pairs in load order. Used by stub UIs that present a roster.

### Find Creature by Name

Input: a display name (string).

Behavior: Linear scan for the first Creature whose `name` matches exactly. Case-sensitive.

Returns: a Creature Accessor, or null.

The exact-match contract keeps this entry point deterministic. Callers wanting fuzzy or prefix lookup do their own normalization on the result of *List Creatures*.

### Get Tier

Input: Creature ID (or Accessor).

Behavior:

1. If the Creature's `tier` field is non-null, return it (the Tier Override).
2. Otherwise resolve Tier from `tags`:
   - For each tag that matches a key in `Tier Breakpoints`, compute the largest index `i` such that `breakpoints[i] ≤ Total Class Level`. Index 0 of every list must be 0, so a Total Level of zero produces Tier 0 on that list.
   - If at least one tag matched, the Tier is the **maximum** across those per-list Tiers.
   - If no tag matched, the Tier is the **minimum** Tier across every list in `Tier Breakpoints` — the cautious fallback for an unclassified Creature.

Returns: integer ≥ 0.

### Get Effective Attributes

Input: Creature ID (or Accessor).

Behavior: Run the *Effective Attribute Computation* pipeline (see Operations). Returns the full attribute map.

Returns: Effective Attribute Map.

### Get Speed

Input: Creature ID (or Accessor).

Behavior:

1. Walk the Creature's Race chain. The Speed is the first non-null `speed` value encountered (leaf wins), or `Default Base Speed` if no entry in the chain declares one.
2. Add aggregated Speed-targeted Modifier amounts, together with what the Creature's Active Effects add to `speed` (Conditions' *Get Modifiers*) — see *Aggregated Modifier Application to Speed* in Operations.

Returns: integer Speed in feet.

Negative results are clamped at zero. The Speed value Creatures returns is the Creature's baseline; Combat / Conditions apply terrain and Condition modifiers on top.

Class-level Speed bonuses (Barbarian's Fast Movement, Monk's Unarmored Movement, etc.) are not stored on the Class entry — they live on the Granted Ability that confers them, as a `modifiers:` entry targeting `speed`. The Aggregated Modifier folds them in via step 2.

### Get Granted Abilities

Input: Creature ID (or Accessor), optional `source` filter (`race`, `class`, or absent for all).

Behavior: Concatenate:

- Race chain Abilities whose `min_level` is ≤ the Creature's current Tier. Chain order is root → leaf; child entries override ancestors on name (see *Race Chain Walk*).
- For each Class Entry the Creature holds: when the Class is an Archetype, the merged `ability_progression` is the parent's progression with the Archetype's appended at each Class Level. For non-Archetype Classes, the Class's own progression. Take entries whose Class Level ≤ the Creature's Class Level in that entry.
- For each Class Entry, the resolved Class's `granted_spells` (the parent's, when the Class is an Archetype that does not override; the Archetype's, when it declares its own).
- For each Class Entry, every entry in `choices.spellcasting` (the spells the player picked for the Class's Spellcasting-type ability). Only counted when the Class's progression actually granted a Spellcasting-type ability at or before the Creature's Class Level. A name the spell Catalog no longer has (no spell, and no per-Tier variant of one) is ignored, never converted into another spell; the same holds for a second spell list (a Mystic Theurge's arcane spells). A Cleric's picked spell series is expanded as usual.
- For each Class Entry, choice-driven abilities looked up through external catalogs. A Cleric's `choices.deity` + `choices.domains` resolves, via `deities.yaml`: the Channel Divinity Talent of each chosen domain that is one of the deity's own domains; and, at Cleric Level ≥ `Deity Channel Divinity Level` ({{Deity Channel Divinity Level}}), the deity's own Channel Divinity Talent. (The legacy single `choices.domain` is treated as a one-element domain list.)
- What the Creature's active Feats grant: a Feat's `grants`, and its Feat Choice where the Feat has `grants_choice` (a Spell as a spell-like ability). An inactive Feat grants nothing.

Deduplicate while preserving first-encounter order. Filter by `source` when supplied.

A Race or Class ability that is a Feat Grant stays in the list under its own name; Feats reads the Slots from them.

Returns: a list of `{ name, source }` records. `source` is one of `race`, `class:<class_key>` or `feat:<Feat name>`. The Class source carries the Class key so consumers (e.g. Floor Ability's `level_for_ability`) can recover the granting Class. Spells contributed via `choices.spellcasting` (and via deity/domain) report the granting Class as their source.

#### Kesser — Reversal Table (d10)

The deity Kesser's level-{{Deity Channel Divinity Level}} Channel Divinity, **Kesser's Gambit** (`talents.yaml`, `roll_table: Kesser Reversal Table`), is a Reaction triggered on an attack or spell roll. The channeler rolls a d10 here; **Channel Successes** scale the entries. The table below is the canonical description; it is provided as data in `../abilities/roll_tables.yaml` and rolled in combat through the Roll Table Stub (`../ui/encounter_roll_table_stub.md`). Kesser's Ring (`../equipment/equipment_config.yaml` → *Unique Items*) grants the same Gambit, rolled with **Evocation** rather than a Cleric's **Invocation**.

| d10 | Effect |
|---|---|
| 1 | **Disaster.** Channel Successes are added or subtracted, whichever is worse for the cleric, to all checks. |
| 2 | **Backfire.** Attack causes a magical explosion. The damage dealt is dealt again to all creatures within 30'. A Charisma check against Channel Successes can reduce the damage taken by half. |
| 3 | **Sympathy.** Both attacker, channeler, and target take the attack's damage in full. Channeler can choose to increase or decrease damage by Channel Successes but must make the same choice for all affected creatures. |
| 4 | **Counter.** The target gets a free weapon attack after this attack resolves with starting successes equal to Channel Successes. |
| 5 | **Wild Deflection.** Attack changes target to a random creature in range instead — channeler picks if ties. |
| 6 | **Reversal.** Attacker and target swap tiers and dice for the attack. |
| 7 | **Surprise.** Target is flatfooted for this attack and all dice spent on defence are lost. Channeler can choose to increase or reduce damage dealt by Channel Successes. |
| 8 | **Naked.** Attacker's sword and target's armor teleport to a random square within 30'. Both gain a Charisma save against Channel Successes to resist. If a weapon teleports, the attack still resolves with a natural attack instead. |
| 9 | **Lucky Break.** All creatures gain a luck bonus or penalty on their roll equal to Channel Successes. |
| 10 | **Crit.** Channel Successes are added or subtracted, whichever is best for the channeler, to all checks. |

### Look up Class

Input: a Class key.

Behavior: Resolve through `creatures_advancement.yaml`'s `Classes:` map. When the entry has `parent_class`, apply the Archetype merge rules described above and return the resolved entry. The resolved entry retains the looked-up key (so `arcane_trickster` is reported as `arcane_trickster`, not `rogue`).

Returns: a Class Catalog Entry (post-merge for Archetypes), or null when the key matches nothing.

### Look up Race

Input: a Race key.

Behavior: Walk the `parent:` chain from the named entry. Apply the *Race Chain Walk* rules to produce a single resolved Race description.

Returns: a resolved Race Entry containing `size`, `speed`, `attribute_adjustments` (the per-attribute accumulated map), `attribute_substitution`, `abilities` (the chain-resolved list, with context entries flattened) and `weapon_proficiencies` (the chain's lists joined), plus the original `race_key` that was queried. Returns null when the key matches nothing.

### Get Aggregated Modifiers

Input: Creature ID (or Accessor), optional `target` filter (string).

Behavior: Walk every always-on Granted Ability via Abilities' *Get an Ability's Modifiers*. A Spell, or any Ability with an activation time, is skipped: its Modifiers come with the Effect its use lays. For each Modifier Entry, evaluate `add` against the level the Ability is held at and the Tier (see *Aggregated Modifier Entry*). Build an Aggregated Modifier Entry tagged with the source Ability name. Skip entries with `add = 0`. Filter by `target` when supplied.

Returns: a list of Aggregated Modifier Entries. Order: by Granted Ability order from *Get Granted Abilities*, then by Modifier Entry index within the Ability.

Per-Bonus-Type stacking is the consumer's concern (Combat folds these into Rolls; Conditions may bucket them with its own Active Effects). This entry point does not collapse.

### Get Max Hit Points

Input: Creature ID (or Accessor).

Behavior: Evaluate `HP Formula[tier]` from `creatures_advancement.yaml` against the Creature's Effective Constitution. Add `hp_bonus` Aggregated Modifier amounts (per-Bonus-Type stacking applied here — see Operations).

Returns: integer ≥ 0.

### Get Max Mana

Input: Creature ID (or Accessor).

Behavior: Evaluate `Mana Base Formula[tier]` from `creatures_advancement.yaml` against the Creature's Effective Intelligence. Add per-Class Mana contributions: each Class Entry contributes `class.mana_per_level × class.level`. Add `mana_bonus` Aggregated Modifier amounts.

Returns: integer ≥ 0.

### Serialization

- **Load Creatures** — accept a dict of `id → Creature Record`. Validate every entry (see *Validation* in Operations). Replace the loaded set.
- **Save Creatures** — produce the same shape.

Creatures does not own when to persist; the consuming project drives that.

## Creature Accessor

The interface returned by *Look up Creature*. Every method reads fresh from the underlying record.

| Method | Returns | Description |
|---|---|---|
| `id` | integer | Creature ID. |
| `name` | string | Display name. |
| `player` | string or null | The Player Name field from the record (null for DM-run Creatures). |
| `group` | string | Group classification. |
| `tags` | list of string | Tags. |
| `race` | string | The Race key stored on the record. The resolved Race chain is accessible via `record` or *Look up Race*. |
| `tier` | integer | Equivalent to *Get Tier*. |
| `total_level` | integer | Sum of Class Levels across the `advancement.classes` map. |
| `class_summary` | list of `(class_key, level)` | One per Class Entry, in stored order. Archetype keys are reported as themselves, not the parent's. |
| `level_for_class(class_key)` | integer | The Class Level the Creature has in the named Class. Zero when the Class is absent. |
| `attribute_value(attr)` | integer | Equivalent to *Get Effective Attributes*`[attr]`. The value Proficiencies and Combat read. |
| `base_attribute_value(attr)` | integer | The raw Base Attribute before Racial Adjustment and Inherent bonuses. UI surfaces consult this for display. |
| `ranks_for(key)` | integer | The Creature's ranks in the given concrete proficiency key. See *Ranks Computation* in Operations. The key must not end in `_`. |
| `rank_sources(key)` | list of `{class_key, level, category, rate, ranks}` | Each Class Entry's part in `ranks_for(key)`; the `ranks` sum to it. `category` is the Proficiency Category the Class gives the key (for a Skill, *Skill Rate Resolution* as if trained). `rate` is the category it advances at: null for a Skill the Class Entry has not trained, which gets no ranks. |
| `has_ability(name)` | boolean | True iff `name` appears in the Granted Abilities list. |
| `level_for_ability(name)` | integer | The level relevant to the granting source — Class Level when granted by a Class (including spells contributed via that Class's `choices.spellcasting` or `choices.deity`/`choices.domain`), the Creature's current Tier when granted by Race. Used by Proficiencies' Floor Ability and similar formulas. Zero when the Creature lacks the Ability. |
| `speed` | integer | Equivalent to *Get Speed*. |
| `max_hit_points` | integer | Equivalent to *Get Max Hit Points*. |
| `max_mana` | integer | Equivalent to *Get Max Mana*. |
| `hit_points_breakdown` | `{tier, formula, vars, base, modifiers, total}` | The parts behind *Get Max Hit Points*: the Tier's `HP Formula` entry, the values it read, its result, and the summed `hp_bonus` Aggregated Modifiers. `total` is `max_hit_points`. |
| `mana_breakdown` | `{tier, formula, vars, base, classes, modifiers, total}` | The parts behind *Get Max Mana*. `classes` lists `{class_key, level, per_level, amount}` for each Class Entry. `total` is `max_mana`. |
| `granted_abilities(source = null)` | list of `{name, source}` | Equivalent to *Get Granted Abilities*. |
| `aggregated_modifiers(target = null)` | list of Aggregated Modifier Entry | Equivalent to *Get Aggregated Modifiers*. |
| `spell_points` | list of `{class_key, mode, budget, spent, missing, not_allowed, over_tier, max_tier}` | One entry per Class Entry whose Class buys spell versions with points (Arcane Study Points or Spell Points): its budget, the points its picks spend, and the picks that break a rule. |
| `spell_study` | list of `{class_key, mode, free, forget, learn}` | One entry per such Class Entry: the points left and the changes *Study Spells* would accept now. See *Study Spells* in Operations. |
| `level_up_options` | list of `{class_key, level, new_class, tier, new_tier, tier_by_level, gains, tier_picks, archetypes, purchases}` | One entry per Class Entry the Creature has levels of its own in: what one more level there would bring. See *Level Up* in Operations. |
| `tier_attribute_advancement` | list of attribute keys | The stored flat list of focused-bonus picks. The chunking by Tier is internal to *Effective Attribute Computation*. |
| `record` | Creature Record | Read-only view of the raw record. Stubs use this for display fields Creatures has no opinion on. |

The Accessor never mutates the record. Mutations go through the *Update* entry points below.

### Update entry points

These mutate the underlying Creature Record and persist on Save Creatures.

- **Set Tier Attribute Advancement** — `(creature_id, [attribute keys])`. Replaces the entire flat list wholesale. Validates that every entry is a recognized attribute key. The validator does *not* enforce that the list length matches the Creature's current Tier — a list shorter than that is treated as forgoing trailing picks.
- **Set Tier Override** — `(creature_id, integer or null)`. Writes the Creature's `tier` field.
- **Set Class Level** — `(creature_id, class_key, level)`. Adds the Class Entry to `advancement.classes` when absent. Removing a Class is `level = 0` with a follow-up *Prune Empty Classes*. Rejects when adding a Class would violate Archetype Exclusivity (the Creature already has the parent or one of the named Class's siblings).
- **Set Trained Skills** — `(creature_id, class_key, [skill_keys])`. Replaces the list under that Class Entry's `skills` field.
- **Set Class Choices** — `(creature_id, class_key, choices_dict)`. Replaces the named Class Entry's `choices` map wholesale. Cleric's `{deity: "...", domain: "..."}`, a spellcaster's `{spellcasting: [<spell_name>, ...]}`, Bard's Versatile Performance choice, etc., all route through this. The dict is stored opaquely; Creatures does not validate the keys or values beyond confirming they're a string-keyed dict.
- **Study Spells** — `(creature_id, class_key, forget, learn, replace)`, the last three each a spell version name or null. Makes one change to that Class Entry's `choices.spellcasting` under *Study Spells* (Operations), keeps the entry's other choices, and saves the Creature's data file. Returns null, or the reason the change was refused — the picks are then left as they were. Rejects a Creature without that Class, and a Class that buys no spell versions with points.
- **Level Up** — `(creature_id, class_key, picks)`, the picks being `archetype` (a class key), `tier_picks` (attribute keys), `skills` (class key → Skill keys), `deity`, `domains`, `spells` (spell series, or spell names) and `purchases` (a list of `{learn, replace}` spell version names); each may be left out when the level does not ask for it. Raises that Class Entry by one level — or adds it at level 1 — under *Level Up* (Operations), stores the picks, and saves the Creature's data file. Returns null, or the reason the level was refused — the record is then left as it was.

*Set Class Level* does not fill `tier_attribute_advancement` when the new level reaches a Tier: until entries are appended to the list, that Tier's chosen bonuses simply don't apply. *Level Up* is the entry point that asks for them.

### Spawn Creature From Template

Inputs: `template_id` (integer Creature ID of an existing record), optional `name_override`, optional `loot_table` override.

Behavior:
1. Read the template's Creature Record. Refuse if not found.
2. Allocate a fresh ID — one past the current maximum across every loaded Creature Record (all `creatures_data_*` files combined).
3. Deep-copy the template's fields into a new Creature Record at the new ID. Apply `name_override` and `loot_table` overrides when provided.
4. Add the new record to the dataset.

Returns: the new Creature ID.

The new record is persistent — it lives in the same dataset as PCs and templates and is round-tripped by Save Creatures. Lifecycle management (deletion after combat resolution) is the caller's responsibility. The post-combat loot stub in Equipment is the conventional caller for cleanup via *Delete Creature*.

When the template carries a `race_table`, the spawn rolls it (weighted by `chance`, using the caller-supplied `rng`) to pick a concrete `race`, writes that onto the spawn, and clears the spawn's `race_table`. The consuming project seeds this resolved `race` as a roll variable when rolling the `equipment_table`, so race-aware loadouts can branch with `when: { race: <race> }`. A `class_table` resolves the same way (same `rng`): the chosen entry replaces the spawn's `advancement.classes` with one Class Entry, and the table is cleared. A `spell_loadout` is rolled after these (see *Roll Spell Loadout*).

The spawn deep-copies the template's `equipment_table` (when present). Creatures itself does not roll it — generating the spawn's loadout is the consuming project's job, performed immediately after this call (and after *Roll Random Encounter*): roll the `equipment_table` via Equipment's *Roll Loot Table*, *Add Item* each produced Stack to the spawn, then *Reconcile Loadout*. Equipped rows in the table become the spawn's combat loadout; non-equipped rows (coins, trophies) are carried and collected by *Collect Combat Loot* on death.

### Roll Spell Loadout

A template's `spell_loadout` names a **Spell Loadout** (`spell_loadouts.yaml`). *Spawn Creature From Template* rolls it last, with the same `rng`, once the spawn's race, Class, skills and Tier picks are settled; the spawn's `spell_loadout` is then cleared. The loadout fills the first Class Entry whose `spell_selection.mode` is `prepared`, `spontaneous` or `divine`. A spawn with no such Class Entry keeps its choices as they are.

| Field | Type | Meaning |
|-------|------|---------|
| `always` | list of entries | Bought first, in the order written. |
| `from` | list of entries | The weighted pool the rest is drawn from. |
| `deity` | list of deity names | Cleric loadouts only: the deities one is drawn from. Absent: any deity. |
| `domains` | list of domain names | Cleric loadouts only: the domains the spawn prefers. |

An entry is a spell series (a bare name, or `{ series:, weight: }`) or one version of a series (`{ spell:, weight: }`). `weight` defaults to 1. An entry the Class cannot learn is ignored.

**Classes that buy versions with points** (`prepared`, `spontaneous`). Every purchase follows *Study Spells*: the Class's pool, its budget at the spawn's Class Level and Effective Intelligence, its costs, the Spell Tier Limit, and for a Prepared Caster the lower versions a version rests on. Picks the Class Entry already holds are kept and count against the budget.

1. An entry's purchase is the highest version it covers that the points left can pay for, above any version of that series already held. A series covers all its versions; a `spell` entry covers that version and the ones below it. A Prepared Caster buys the lower versions it lacks with it, and the whole purchase must fit. A Spontaneous Caster holding a lower version buys the new one in its place, for the difference. Where a series has several versions at one Tier, one of them is drawn.
2. Each `always` entry makes its purchase, in order. One that can buy nothing is skipped.
3. Then, while any `from` entry has a purchase: one of those is drawn by weight and makes it.

Points left over stay unspent.

**A Class that picks a deity** (`divine`).

1. **Deity**: the one the Class Entry already has (a `class_table` row may give one), else one drawn from the loadout's `deity` list.
2. **Domains**, up to the Class's `spell_selection.domains`, none of them anathema to the deity: those the Class Entry already has, then draws from the loadout's `domains`, then draws from every other domain.
3. **Series**, up to the Class's `spell_selection.series_picks`, all of them series a Cleric with those domains may pick: those the Class Entry already has, then the `always` entries in order, then weighted draws from `from`, then draws from the rest.

The consuming project seeds the spells the spawn knows as the roll variable `spell` when it rolls the `equipment_table`: every version name the spawn holds and the name of each one's series, so a loadout row can read `when: { spell: Fireball }`.

### Delete Creature

Inputs: Creature ID.

Behavior: Remove the Creature Record from the dataset. Idempotent — no error if the ID is absent.

Returns: nothing.

Creatures does **not** cascade the delete into other domains. Callers are expected to clean up Conditions state, Equipment inventory owned by `creature:<id>`, and any Combat Combatant pointing at the deleted ID — typically via Equipment's post-combat loot stub, which composes *Collect Combat Loot* + Combat's *Remove Combatant* + *Delete Creature* in sequence.

### Roll Random Encounter

Inputs: Random Encounter Table ID, optional Random Seed (for deterministic testing).

Behavior:
1. Read the Random Encounter Table by ID.
2. Iterate the table's `rolls` in order. For each Random Encounter Row:
   - Evaluate `when` against the current Roll Variables; skip if any pair mismatches.
   - Resolve the Row by its shape (Guaranteed / Independent Chance / Weighted Choice / Gated Weighted Choice).
   - If the Row publishes via `as`, store the resulting `key` in Roll Variables. A skipped Row does not publish.
3. For each Spawn Ref in every resolved row, evaluate `count` (dice expressions roll now) and call *Spawn Creature From Template* that many times with the Ref's overrides. Collect the new Creature IDs in roll order.

Returns: the list of new Creature IDs.

*Roll Random Encounter* does not add the new Creatures to any Combat. The caller follows up with Combat's *Add Combatant* per ID.

### Load Random Encounter Tables / Save Random Encounter Tables

- **Load Random Encounter Tables** — accept a dict of `table_id → Random Encounter Table Entry`. Validate every entry (rows reference real template IDs; `count` parses; `loot_table` overrides reference real tables in Equipment). Replace the loaded set.
- **Save Random Encounter Tables** — produce the same shape.

### Add Random Encounter Table / Remove Random Encounter Table

- **Add Random Encounter Table** — `(table_id, Random Encounter Table Entry)`. Validates and inserts; refuses on duplicate ID.
- **Remove Random Encounter Table** — `(table_id)`. No-op when absent.

## Operations

### Effective Attribute Computation

Reads the Creature Record. For each attribute `a`:

1. `base = attributes[a]`.
2. `racial = racial_adjustment_for(race)[a]` — see *Racial Adjustment Resolution*.
3. `per_tier = Tier Minimum Inherent Bonus[tier]` — read directly from `creatures_config.yaml`'s per-Tier list.
4. `chosen` = the sum, over Tiers `2..tier`, of what that Tier's picks of attribute key `a` add: `Per-Tier Inherent Chosen Bonus Amount` for the first pick of `a` at the Tier, and `floor(Per-Tier Inherent Chosen Bonus Amount / Repeated Chosen Bonus Divisor)` for each further pick of `a` at the same Tier. A Tier's picks are its slice of `tier_attribute_advancement`: the slice is built by walking the Tiers in order, taking `Tier Inherent Chosen Bonus Count[t]` entries from the head of the list for each Tier `t`. Tier 1 grants only the Per-Tier Inherent Bonus, not the Chosen Bonus — the Chosen Bonus begins at Tier 2.
5. `effective = max(Minimum Attribute Score, base + racial + per_tier + chosen)` — every Effective Attribute floors at `Minimum Attribute Score` ({{Minimum Attribute Score}}), so racial penalties (notably beasts' -8 Int) never drive a score below it.
5a. Ability Damage: `effective = max(0, effective − damage)`, `damage` being Conditions' Ability Damage to `a`, all Severities summed. Every reader — Checks, Saves, Hit Points, Mana Max, the Toxicity Threshold — gets the lowered score. The score before this step is the *Undamaged Attribute*.
6. An attribute in the Race's `attribute_substitution` takes the effective value of the attribute it maps to (Undead: Constitution = Charisma). Its own `attributes` value is ignored.

With the default `Tier Minimum Inherent Bonus: {{Tier Minimum Inherent Bonus}}`, step 3 produces +{{Tier Minimum Inherent Bonus > 0}} at Tier 0, +{{Tier Minimum Inherent Bonus > 1}} at Tier 1, +{{Tier Minimum Inherent Bonus > 2}} at Tier 2, and so on. Tier 1 is the first Tier with a non-zero Per-Tier Inherent Bonus; Tier 2 is the first Tier with chosen bonus picks (per `Tier Inherent Chosen Bonus Count: {{Tier Inherent Chosen Bonus Count}}`).

### Attribute substitution

Undead have no Constitution score and use Charisma in its place (`creatures_race.yaml`: `attribute_substitution: { con: cha }`). Every reader of Constitution — Hit Points, saves, the Combat Pool — gets Charisma through step 6 of *Effective Attribute Computation*, and the attribute breakdown reads `base (cha)`.

A substituted attribute has no score of its own, so the Accessor's *Scored Attributes* (the Undamaged Attributes less the substituted ones) is what Conditions is given for its attribute-at-zero and death checks: Ability Damage to an Undead's Constitution never drops or kills it.

### Tier Attribute Advancement Chunking

The `tier_attribute_advancement` list is interpreted Tier-by-Tier. Walking Tiers `t = 2, 3, …, Creature's current Tier`, take `Tier Inherent Chosen Bonus Count[t]` entries from the head of the unconsumed portion of the list. The entries taken on Tier `t` are that Tier's picks.

A list shorter than the cumulative count is allowed and means the trailing Tiers' picks are forgone. A list longer than the cumulative count is also allowed (storing future picks ahead of time); only the chunks up to the Creature's current Tier apply.

### Racial Adjustment Resolution

Resolve the Race chain (root → leaf). Per attribute, sum the contributing entry's `attribute_adjustments[a]` (when present) across every entry in the chain. The `all: N` shorthand on any single entry expands to `+N` on every attribute key the project defines; mixing `all` with per-attribute entries on the same entry is rejected at load time.

### Ranks Computation

Given a proficiency key:

1. **Save key** (`<attr>_save` where `<attr>` is a recognized attribute key, by convention used by callers that build save Rolls): for each Class Entry, the rate is `aligned` if `<attr>` is in the resolved Class's `saves.aligned`, `opposed` if `<attr>` is in `saves.opposed`, otherwise `unaligned` (the medium rate — the rate for a Save Attribute the Class lists in neither set). `ranks = sum over Classes of floor(Class Level × Proficiency Advancement Rates[rate])`. Every Class contributes to every Save Attribute — "every Class trains every Save."
2. **Martial** (literal key `"martial"`): `ranks = sum over Classes of floor(Class Level × Proficiency Advancement Rates[resolved_class.martial_advancement])`. Martial is computed from the Class's `martial_advancement` field, never from `aligned_proficiencies`/`unaligned_proficiencies`/`opposed_proficiencies` — those lists never name `martial`. The `martial` entry in `skills.yaml` exists only to supply the driving attribute (`dex`) for Proficiency Prowess.
3. **Skill key** (any other key): for each Class Entry, run *Skill Rate Resolution* (see below) to obtain a rate of `aligned`, `unaligned`, `opposed`, or null. A null rate means the Creature gains no ranks for that Skill from that Class (untrained-and-not-opposed); the Skill is treated as zero contribution from that Class. `ranks = sum over Classes of floor(Class Level × Proficiency Advancement Rates[rate])` summing only Classes that produced a non-null rate.
4. **Granted-Ability ranks** are not produced here; Abilities don't add ranks, they add Modifiers via `modifiers:`.

The Floor Ability lift is *not* applied here — Proficiencies handles that on top of the ranks Creatures returns. Creatures returns ranks; Proficiencies layers the Floor Ability.

### Skill Rate Resolution

Given a queried Skill key `k` and a resolved Class entry (Archetype-merged when applicable), the rate is determined in this order. A null rate means the Creature gains no ranks from that Class for this Skill.

1. If `k` is not in the Creature's `skills` list for this Class Entry, the rate is null. Untrained Skills accrue no ranks regardless of how the Class categorizes them.
2. Otherwise, if `k` (or `k`'s longest matching Set Skill prefix) appears in the resolved Class's `opposed_proficiencies`, the rate is `opposed` — unless the Class Entry's `choices.deity` lists `k` in its `unaligned_proficiencies` ([deities.yaml](deities.yaml)), which makes it `unaligned`.
3. Otherwise, if the resolved Class effectively declares `aligned_proficiencies` (inclusion form): if `k` (or its prefix) appears in the list, the rate is `aligned`; otherwise `unaligned`.
4. Otherwise, if the resolved Class effectively declares `unaligned_proficiencies` (inverse form): if `k` (or its prefix) appears in the list, the rate is `unaligned`; otherwise `aligned` (the inverse-form default).
5. Otherwise (the resolved Class declares neither inclusion nor inverse form): the rate is `unaligned`.

For an Archetype, the effective proficiency lists are computed per *Archetype* in Common Types: the parent's lists and form are the baseline and the Archetype's lists move the Skills they name. A Skill the Archetype names in `aligned_proficiencies` is Aligned even if the parent did not categorize it; every Skill it does not name keeps the parent's rate.

The Set Skill prefix resolution reuses Proficiencies' *Prefix Match* rule: a bare Set Skill key (e.g. `perform_`) in any of the three lists matches every Set Instance (`perform_sing`) the Creature could train.

### Aggregated Modifier Application to Speed

In step 2 of *Get Speed*, the Creature's unconditional Aggregated Modifiers with `target = "speed"` (those with no `descriptors`) and the `speed` Modifiers of its Active Effects apply together with per-Bonus-Type stacking: within each Bonus Type, the largest positive amount and the most-negative amount (each appearing only if at least one entry of that sign exists) survive; sum the survivors.

This mirrors Conditions' *Get Modifiers* shape so the consuming project's Modifier handling is uniform across "always-on from Granted Abilities" (Creatures) and "active per-Creature Effects" (Conditions). Combat is the natural consumer when both are needed.

### Max Hit Points and Max Mana Formula Composition

`Max HP = floor(HP Formula[tier])` where `HP Formula` is a per-Tier list of expressions in `creatures_advancement.yaml`. The expressions reference `con` — substituted with the Creature's Effective Constitution at evaluation time. The resulting integer is added to the per-Bonus-Type aggregated `hp_bonus` amount.

`Max Mana = floor(Mana Base Formula[tier]) + sum over Classes of (resolved_class.mana_per_level × class.level) + aggregated mana_bonus`. `Mana Base Formula` is a per-Tier list of expressions in `creatures_advancement.yaml`.

Both formulas accept `+`, `-`, `*`, `/`, `()`, integer literals, and the attribute symbols `str` / `dex` / `con` / `int` / `wis` / `cha` (resolved to the Creature's Effective Attribute). Other symbols are a configuration error. Division rounds down, so `floor(…)` may be written around one and changes nothing.

A Tier beyond the configured `HP Formula` or `Mana Base Formula` array is an error rather than a clamp.

### Tier Attribute Advancement Validation

When *Set Tier Attribute Advancement* is called with list `L`:

- Every entry of `L` must be a recognized attribute key.
- The list length is not strictly bounded — entries beyond the cumulative `Tier Inherent Chosen Bonus Count` summed up to the Creature's current Tier are allowed (they store future picks). Entries past the current Tier's reach simply don't apply yet.

Duplicates within `L` are allowed. The same attribute picked again at a later Tier gains the full amount again; picked twice on one Tier-Up, the second pick gains `floor(Per-Tier Inherent Chosen Bonus Amount / Repeated Chosen Bonus Divisor)`.

### Archetype Resolution

Resolve a Class Entry's key against `creatures_advancement.yaml`'s `Classes:` map:

1. If the key matches an entry whose `parent_class` is null, return it verbatim.
2. If the key matches an entry whose `parent_class` is non-null, apply the Archetype merge rules (see *Archetype* in Common Types) against the parent and return the merged entry. The resolved entry retains the looked-up Archetype key.
3. If the key matches nothing, raise a configuration error at load time. Lookups at runtime treat the unknown key as zero contribution and emit a warning.

The Class Entry on the Creature always carries the resolved key — whether top-level Class or Archetype — so reverse lookups (Granted Ability source attribution) name the Archetype when the Creature took the Archetype.

### Casting Skill

The Skill a Creature casts a Spell with is decided by where it has the Spell from, not by the Skills the Spell lists alone:

1. **A Spell a Class gave it** (*Get Granted Abilities*, source `class:<key>`) is cast with that Class's `casting_skill`. Where that is a bare Set Skill key, the Spell decides which Skills of the set serve. A Spell that names Skills of the set (`perform_woodwind`) is cast with one of those, trained or not. A Spell that lists the bare Set Skill key, or no Skill of the set, is cast with any Skill of the set its caster has trained. Among the Skills that serve, the caster picks at each cast; with none picked, the one of them it is best at. A pick outside those Skills is not kept.
2. **Any other Spell** — one an Item grants, a spell-like ability of a Race ([abilities_design.md](../abilities/abilities_design.md) → *Spell-like abilities*) — is cast with the one it is best at of the Skills the Spell lists and the Universal Spell Casting Skills ([equipment_design.md](../equipment/equipment_design.md) → *Item Forms → Casting skill*). So is a Spell of a Class that names no `casting_skill`, and of a caster that has trained no Skill of its Class's set.

Best is the highest bonus, then the highest Prowess, as that section has it. A Spell two of a Creature's Classes give it is cast as the first of them, in the order of its Class Entries; one its Race gives it as well is its Race's.

The Skill decides the casting check, the Spell's `rank` and its Concentration's Skill. A caster with no ranks in its Class's Skill still casts with it: untrained, at a `rank` of 0.

An Archetype's casting Skill is Aligned only when it is the parent Class's. One the Archetype adds — its own `casting_skill`, or that of a second spell list (a Mystic Theurge's Arcana) — is Unaligned: the Archetype's proficiency lists never make it Aligned.

Who may cast at all is Abilities' ([abilities_design.md](../abilities/abilities_design.md) → *Who casts a Spell*).

### Archetype Exclusivity

A Creature's `advancement.classes` map must not contain both a Class and one of its Archetypes. The loader inspects every entry: for each key with `parent_class: X`, the map must not also contain key `X`; conversely, for each top-level Class `X` present in the map, the map must not contain any key whose `parent_class` is `X`. Violations are rejected with an Archetype Exclusivity error naming both keys.

Two Archetypes of the same parent may not coexist either — a Creature cannot be both an Arcane Trickster and any other Rogue Archetype simultaneously. The same rule covers that case (the second Archetype's `parent_class` is `rogue`, which collides with the first's parent chain).

### Study Spells

One change to the spell versions a Class Entry holds, for a Class whose `spell_selection.mode` is `prepared` or `spontaneous`. The budget, costs, pool and Spell Tier Limit are that Class's `spell_selection` (`creatures_advancement.yaml`).

A **Prepared Caster** (`prepared`) studies for a day: it forgets one version, learns one, or both.

- A version can be forgotten only when the Class Entry holds no higher version of the same spell.
- A version can be learned only when the Class Entry holds every lower version of the same spell. The version forgotten that day does not count as held.

A **Spontaneous Caster** (`spontaneous`) buys only when it levels up, and forgets nothing. It learns one version, outright or in place of a lower version of the same spell that it holds; the lower version then leaves its picks.

Either way the version learned must be one the Class can buy: in its pool, not already held, not above its Spell Tier Limit, and not advanced unless the Class learns advanced spells. The points spent afterwards — the cost of every version held — must not exceed the budget. A forgotten or replaced version stops counting first, so a replacement costs the difference between the two versions.

A change that breaks a rule is refused whole, with the reason. A pick the Class's pool does not recognize is neither offered nor touched. The new version is stored under its name in key form (`hideous_laughter`).

**Study options** (the Accessor's `spell_study`) are what would be accepted now: the points left, the versions that could be forgotten, and the versions that could be learned, each with its cost and both lists by Tier, then name. A Spontaneous Caster's version appears once outright and once for each lower version it could replace. A version the points cannot cover is left out — for a Spontaneous Caster against the points left, for a Prepared Caster against the points left plus those of the dearest version it could forget without needing it.

Study Spells does not track time or how often it is used. The day a Prepared Caster's study takes is the caller's to enforce. A Spontaneous Caster's purchases belong to *Level Up*, which makes them through these rules.

### Level Up

One Class Level: one more in a Class the Creature has levels of its own in, or the first in a Class it could add. A Class Entry flagged `borrowed` does not level.

**A new Class** is any Class Catalog Entry that is not an Archetype, that the Creature has no entry for, and that is not the Parent Class of an Archetype it holds — nor, for a Creature tagged `player_character`, an `npc_class`. Its Class Entry is added after the others, at level 1.

The level asks for these picks, in this order. Each is checked against the record as the picks before it left it:

1. **Archetype.** A Class Entry the level leaves at `Archetype Level` or above, whose Class is the Parent Class of at least one Archetype, may take one of them. It must take one when its Class offers `Archetype Required Count` Archetypes or more. The Archetype takes the Class Entry over: the entry keeps its place, level, Skills and choices under the Archetype's key, and every pick below is the Archetype's. An Archetype is taken no other way, and is not given back.
2. **Chosen bonuses.** The count owed is the sum of `Tier Inherent Chosen Bonus Count[t]` over Tiers `2..T`, less the length of `tier_attribute_advancement`, never below zero — `T` being the Tier the Creature has once the level is gained. Exactly that many attribute keys must be given; they are appended to the list. A Creature whose earlier picks were never made is so asked for them at its next level. Under a Tier Override the level reaches no new Tier, and `T` is the override.
3. **Skills.** A new Class trains the Skills the `Multiclass Skill Pick Formula` counts for it. Every other Class Entry of the Creature's own trains one Skill for each point its Skill Pick Budget (`Skill Pick Formula`) rose by with the level. Both formulas read the Class's `bonus_skills` and the Creature's Intelligence as the record alone gives it once the chosen bonuses are in: Base, Racial Adjustment and the per-Tier bonuses — no Aggregated Modifier, no Condition. Exactly the Skills owed must be given for each Class Entry, under its key after the level: catalog Skills or Set Instances (never a bare Set Skill) that the entry does not train already. Taking an Archetype with the level changes nothing here: the Class Entry keeps the Skills it trains.
   **Versatile Performance.** When the level gives the Class the Substitution Ability, and the Creature trains a source of the Substitution Map: one such source, recorded as `choices.versatile_performance`, and for each Skill the entry trains that the source covers, that Skill kept or another the entry does not train in its place.
4. **Deity**, for a Class whose `spell_selection.mode` is `divine` and whose entry holds no deity, domain or spell: a deity of `deities.yaml`, `spell_selection.domains` domains — any but the deity's `anathema` — and `spell_selection.series_picks` of the spell series those domains offer, or all of them when they offer fewer.
5. **Spells**, for a Class that learns a count of each Tier (`spell_selection.mode: tiered_count`): for each Tier, the count its `by_level` row gives the new Class Level, less the spells of that Tier the entry holds. Exactly those must be given, from the Class's pool, none of them held.
6. **Purchases**, for a Spontaneous Caster's Class (`spell_selection.mode: spontaneous`), and for a Prepared Caster's (`prepared`) while its entry holds no spell: any number of versions, each learned under *Study Spells* at the new Class Level, the Tier the level reaches, and the Effective Intelligence the chosen bonuses give. They are bought in the order given, each against the picks the one before left. Points left unspent stay in the budget.

A level that breaks a rule — a Class the Creature neither levels in nor could add, an Archetype not on offer, a Perform not trained or a swap of a Skill it does not cover, an unknown attribute key, the wrong number of chosen bonuses, Skills, domains, series or spells, a purchase *Study Spells* refuses, a pick the level does not ask for — is refused whole, with the reason: nothing of it is kept.

Everything else the level brings is computed from the record and needs no pick: Tier, ranks, Max Hit Points, Max Mana, the Abilities of the Class Ability Progression, and the larger budget of a Prepared Caster that holds spells, which it spends through *Study Spells*.

**Level-up options** (the Accessor's `level_up_options`) are, for each Class Entry of the Creature's own, what a level there would bring now: the Class Level and Tier it has, the Tier it would reach (and, under a Tier Override, the Tier its Total Class Level would give it), the Granted Abilities it would gain, the count of chosen bonuses owed, the Archetypes it may take and whether it must, and — for a Class that buys with the level — the points left at the new level with the versions they could buy, as *Study options* lists them. The Abilities and the purchases are the Class's own: an Archetype taken with the level changes both.

Level Up does not decide when a level is earned, and cannot take one back. It leaves a Tier Override as it is.

### Validation

Every Creature Record is validated at load time:

- `id` is a positive integer, unique across every loaded `creatures_data_*` file.
- `race` resolves to a Race entry in `creatures_race.yaml`. The chain walk terminates (no cycles, root has null `parent`).
- Each `advancement.classes[key]` resolves through *Archetype Resolution*. `level ≥ 0`. `skills` entries do not end in `_`. Set Instances are accepted; the Set Skill prefix is resolved when computing ranks.
- The `advancement.classes` map satisfies *Archetype Exclusivity*.
- A non-Archetype Class Catalog Entry does not declare both `aligned_proficiencies` and `unaligned_proficiencies`. An Archetype Class Catalog Entry may declare any combination — each is an additive adjustment to the parent's effective categorization.
- Every Class Catalog Entry (or its parent, for an Archetype that omits the field) declares `saves.aligned` as a list of recognized attribute keys. Project convention has exactly two entries per Class; the loader does not enforce the count.
- `attributes` has every required attribute key (`str`, `dex`, `con`, `int`, `wis`, `cha`).
- `tier_attribute_advancement` entries are recognized attribute keys. Length is not bounded.
- `tier`, when non-null, is a non-negative integer.
- `choices` entries (notably `choices.spellcasting`) are stored opaquely. Validation that the spell names within resolve in Abilities is deferred to Abilities (warning at load, ignored at runtime).

Malformed records are rejected with a descriptive error naming the file and id; one malformed record does not silently drop other valid records — the loader rejects the whole file.

## Cross-domain interactions

- **Proficiencies.** Creatures provides the Creature Accessor. Proficiencies reads `ranks_for`, `attribute_value`, `has_ability`, `level_for_ability`. Creatures does not call Proficiencies.
- **Combat.** Combat receives a `creature_lookup` callback wired to *Look up Creature* and stores Creature IDs. Combat reads through the Accessor; per-Combatant *Combat Pool* and Initiative dice counts are computed by Combat using the Accessor's `attribute_value` and `ranks_for("martial")`.
- **Conditions.** Conditions stores per-Creature mutable state keyed by Creature ID; Creatures supplies the inputs Conditions' *Dead?* and *Magic Toxicity Update* need (max HP, attribute scores, Tier, Toxicity Threshold Attribute value). Conditions is invoked *by* the consuming project, not by Creatures.
- **Abilities.** Creatures looks up `modifiers:` lists via Abilities' *Get an Ability's Modifiers*. Creatures does not interpret the Modifier `target` keys — they pass through verbatim to consumers.
- **Equipment.** Equipment ties items to Creatures by ID outside the Creature Record. Item-driven attribute or skill bonuses come back as Active Effects through Conditions / Modifier aggregation at the consumer; they do not enter the Creature Record or the Effective Attribute calculation.

## Responsibilities

### Owned by the Creatures domain

- The Creature Record and its persistence shape.
- Tier computation: Total Class Level → tags → Tier Breakpoints → Tier (with the `tier` field as Tier Override).
- Effective Attribute computation: Base + Racial Adjustment chain + Per-Tier Inherent Bonus + Per-Tier Inherent Chosen Bonus (chunked from `tier_attribute_advancement`).
- Tier Attribute Advancement storage and validation.
- Race chain resolution and Granted Ability roll-up.
- Class / Archetype resolution and Granted Ability roll-up, including Archetype Exclusivity enforcement.
- Per-Class `choices` storage (Spellcasting picks, deity/domain, Versatile Performance subject, etc.).
- Level Up: one Class Level, in a Class the Creature has or a new one, with the picks it asks for.
- Ranks Computation for Skill, Save, and Martial keys.
- Speed computation: Race chain base + aggregated Speed Modifiers (Class-driven Speed bonuses come through Granted Ability `modifiers:` entries, not a Class table).
- Max HP and Max Mana formula composition.
- Modifier aggregation: walking Granted Abilities, evaluating `add` Formulas, returning Aggregated Modifier Entries.
- Producing the Creature Accessor consumed by other domains.
- `creatures_advancement.yaml`, `creatures_race.yaml`, `deities.yaml`, and `random_encounter_tables.yaml` catalogs.
- Load-time validation of Creature Records.

### Explicitly *not* owned here

- **Prowess and Dice Cap.** Proficiencies translates ranks to dice counts.
- **HP damage, Mana spent, Active Effects, Active Afflictions.** Conditions owns per-Creature mutable state. Creatures returns max HP and max Mana; current values are computed by Conditions against those maxes.
- **Combat Pool size.** Combat computes from `martial` ranks + Combat Pool Attribute + Turns Per Round[tier].
- **Initiative dice count.** Combat computes from Initiative Attribute + Initiative Divisor.
- **Per-Bonus-Type stacking.** Aggregated Modifiers are returned uncollapsed; consumers (Combat, Conditions) apply stacking.
- **Ability mechanics.** Spells, Talents, Stateful Abilities, Active Effects: Abilities and Conditions own those. Creatures hands names back.
- **Equipment and Currency.** Equipment owns its own state and aggregates by Creature ID.
- **Per-Creature combat state (initiative string, time tick schedule, etc.).** Combat owns those during an active fight.

### Unassigned (no current owner)

- **Languages.** A Creature's spoken / written language list. Useful for Chronicle and stubs but not currently modeled.
- **Encumbrance.** Carry capacity from Strength has no consumer yet; deferred until Equipment lands its weight rules.
- **Aging.** Tier and Level capture mechanical progression; biological aging (chronological age, lifespan) has no design.
- **Heritage events / story facts.** Background narrative belongs in Chronicle when it lands as a richer entity model; Creatures' `metadata` is the temporary home.
- **Companions and minions.** Creatures linked to one another (familiar, animal companion, summoned creature) currently use independent Creature records; a "controlling Creature" relationship is not modeled.
