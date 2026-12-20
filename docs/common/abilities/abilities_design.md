@chapter 11 Magic and Abilities

# Abilities — Design

@player
Everything a Creature can do beyond swinging a weapon or testing a Skill is an **Ability**: a wizard's Spells, a barbarian's rage, a rogue's sneak attack, the venom in a spider's bite. This chapter gives the rules they all share. The Spells themselves are on the Spell list, and each Class's Abilities are on the Class list.

@implementation
The Abilities module is a strict **reference**: it answers "what does this Ability do?" in a form other modules can consume. It rolls no dice, tracks no active effects, and consumes no resources.

Sibling domains:
- **Conditions** owns the per-Creature state of Stateful Abilities (Rage timer, an inspired creature's Luck, etc.) and the Effect Names catalog. Conditions validates the named-effect strings Abilities emits.
- **Combat** owns the action paths that Triggers fire during, and the geometry of `area`. Combat also computes implicit damage from attack rolls when no damage Effect is declared. Combat reads Bonus Type stacking rules when summing modifier totals on a Combatant.
- **Dice Resolution** owns Roll mechanics; this module's deferred-damage Formulas are evaluated by callers after the relevant Roll.
- **Creatures** aggregates `modifiers:` entries across earned Abilities into the Creature's effective bonus totals.

## What an Ability is

@player
An Ability is either a **Spell** — shaped magic with a Tier and a School, paid for in Mana and cast with a casting Skill — or a **Talent**, which is everything else: a Class feature, a racial gift, a monster's natural weapon.

Abilities work in four ways. An **active** Ability takes an action, and usually Mana or dice. A **passive** one is always on — a standing Bonus to Speed, a Skill or damage reduction. A **triggered** one fires by itself during another action when its Trigger is met. A **Reaction** answers someone else's action, on their turn.

A Creature's Abilities come from its **Race** (some wake only at a higher Tier), its **Class levels**, the **Spells it has chosen** through a Class's spellcasting, a Cleric's **deity and domains**, its **Feats** — a Feat that teaches a Spell gives it as a spell-like ability (see *Learning Spells*) — and its **items**: a Wand lends its Spell while equipped, and some rings and tattoos grant an Ability outright.

## Reading a Spell

@player
Every Spell on the Spell list is described by the same entries.

| Entry | What it tells you |
|---|---|
| **Tier** | The Spell's magical density ({{Tiers}}). It sets the Mana cost and adds to the casting check. Tier 0 counts as {{Tier Zero Value}} in formulas. |
| **School** | Its discipline, sometimes with a **subschool** written after it in brackets — see the Schools below. |
| **Casting Skills** | The Skills the Spell lists — Arcana if none is named. They decide which Classes can learn it, and which Skill casts it from an item or as a spell-like ability, where the universal casting Skill ({{Universal Spell Casting Skills}}) serves as well. A Class casts its own Spells with its own Skill, whatever is listed here (see *Casting a Spell*). |
| **Activation time** | A Main Action unless stated; otherwise Bonus, Reaction, Free, a full turn, several turns, or minutes and more. A time may be random: dice of turns or minutes, rolled as the cast begins. |
| **Range** | Self, Touch, Close, Medium, Long, a distance in feet, or a distance per Rank of the Spell's own. |
| **Target** | Yourself, an object, a number of creatures, or **all**: every creature in range that the Spell's text covers — every ally, every foe. A *willing* Spell does nothing to a creature that refuses it. |
| **Area** | A shape and a size on the map, for Spells that fill a space. |
| **Duration** | Instant, a length of time, permanent, or "concentration". |
| **Save** | The Attribute the target saves with, and the result of a failed, a successful and sometimes a fumbled save. |
| **Attack roll** | The Spell is aimed like a weapon and answered with a defense — a Dodge or a Block — not a Saving Throw. |
| **Damage Type** | Sets the Severity of its damage and any side effects (see **Combat**). |

Some Spells add a **prerequisite** (a lower Spell you may need to know first), a **property** such as *language-dependent* (a target that cannot understand you is unaffected), a mark as **advanced** (only some Classes learn those), or the **item forms** the Spell may take.

Unless its entry says otherwise, every Spell has **verbal and somatic components**: a creature that cannot speak cannot cast it, and neither can one that cannot move its hands and arms freely.

The Schools:

{{table: Spell Schools | label: School | value: What it covers}}

A subschool is a narrower discipline inside one School:

{{table: Spell Subschools | columns: school=School, description=What it covers | label: Subschool}}

The casting Skills:

{{table: Casting Skills List | label: Casting Skill | value: Tradition}}

### Rank and Variants

@player
Many entries scale with your **Rank**: your Proficiency Ranks in the Skill you cast with (see **Skills**). "Rank turns" is one turn per Rank, and "1 + Rank" targets grows as you train. Ranges scale too. **Touch** is your reach ({{Default Reach Feet}} feet unless something lengthens it), while **Close**, **Medium** and **Long** each add a set distance per Rank to a base. The **Range Formulas**, in feet:

{{table: Range Formulas | label: Range | value: Feet}}

Most Spells are written as a **series**: the same Spell at each Tier it exists at — every Tier ({{Tiers}}) for a complete series — each version a real step up from the one below, with its own line on the Spell list. A version is named in one of two ways. It may have a name of its own: the Fire series runs {{spells.yaml > Fire > name}}. Or it takes the series name with a **tier word** in front of it or after it: Spiritual Weapon runs {{spells.yaml > Spiritual Weapon > prefix}}. The tier word tells you the Tier:

{{table: tier_words.yaml > Tier Words | label: Tier | value: Tier words}}

A few Spells come instead in **Aspects** — one Spell at one Tier in several flavours: Elemental Dart as {{spells.yaml > Elemental Dart > aspects}} (fire is a series of its own). Either way each version is a **Variant** with its own entry, and you learn and cast the version, not the series.

## Learning Spells

@player
How you gain Spells depends on your Class, and the Class list has the numbers. A Class learns in one of these ways:

- **Spell Points** — a Spontaneous Caster, such as a Sorcerer or a Bard. A pool of points grows with Class Level, and each version costs points by its Tier. A version needs no lower version, so trading one up for a higher version of the same series costs only the difference. You buy when you gain a level, and forget nothing.
- **Arcane Study** — a Prepared Caster, such as a Wizard or an Arcane Trickster. Points again, from Intelligence and Class Level, but you can learn a version only while you hold every lower version of its series, and forget one only while you hold no higher. A day of study forgets one version, learns one, or both.
- **A count for each Spell Tier**, read from the Class's table — a Bloodrager.
- **A plain count** of Spells.
- **Domains** — a Cleric. You choose a deity, then your domains — any but those anathema to the deity — and then a number of Spell series from those on offer: the series cast with Invocation that belong to no domain, and the series of the domains you chose. You know each series you picked at every Tier up to your own. Nothing is granted without being picked.
- **Everything** — a Druid. Every Spell that can be cast with the Class's Skill is yours, with nothing to pick.

With points or domains you never hold a version above your own Tier, and some Classes are held lower still until a set Class Level. A Class also limits which Spells it can learn — by the Skills a Spell lists, its School or its subschool — and only a Class that says so learns versions marked **advanced**.

A Feat, a Race or a Class can also hand you a single Spell outright, as a **spell-like ability**. It costs Mana as the Spell normally does unless its source says otherwise (a familiar's cost twice as much), and whether it uses up any of your points is its source's rule.

## Casting a Spell

@player
You can cast a Spell at its activation time only when something gives it to you: a Class's spellcasting ability, a spell-like ability, or an item that holds it. Knowing of a Spell is not enough; without one of those you cast it only as a Ritual (see *Long Casts and Rituals*).

A cast is a Check (see **Check Resolution**). The target of your Spell is usually its primary roller: the Check is the target's save, and your casting Roll opposes it. A Spell with an attack roll is cast like a weapon attack, and then you are the primary roller.

1. **Pay the Mana.** A Spell costs Mana by its Tier — the **Mana Cost Per Tier** table under this list. Without the Mana you cannot cast.
2. **Find your casting Skill.** Where you have the Spell from decides it, not you (see *The casting Skill* below). It supplies your Dice Cap, Competency and Rank for this cast.
3. **Commit dice.** Roll at least the Action Minimum for the Spell's activation — {{Main Action Minimum}} dice for a Main Action, {{Bonus Action Minimum}} for a Bonus Action, {{Reaction Action Minimum}} for a Reaction — and at most the Skill's Dice Cap. In a fight, every die committed is spent from your Combat Pool.
4. **Find your Target Number.** Start at the Base TN of {{Base Target Number}} and apply the Skill's **Competency**, your **Inherent** Bonus, and a **Guidance** Bonus equal to the Spell's Tier (none at Tier 0).
5. **The target answers** with a Saving Throw or a defense, as the Spell dictates.
6. **Roll.** Against a save, the Check is the target's: its DoIS minus yours is the Degree of Success, and the target saves only when that reaches the Default Success Threshold of {{Default Success Threshold}}. Anything less and your Spell takes hold. A Spell with an attack roll is yours: it hits when your DoIS minus the target's reaches the same Threshold.

{{table: Mana Cost Per Tier | label: Spell Tier | value: Mana}}

The Mana and the dice are spent whether or not the Spell takes hold.

Not every Spell is rolled. One with no save, no attack roll and no damage simply works, and costs exactly its Action Minimum in Combat Pool dice. One that only counts Successes with nobody resisting — a healing Spell staunching a wound, a Spell that draws on a table once for each Success — is rolled unopposed.

**Metamagic.** Shaping a Spell with one or more Metamagic Feats (see **Feats**) takes an additional action spent concentrating before the cast, and a **Concentration Check** — a Check with the Skill you are casting with — that must reach a Success Threshold of the number of Metamagic Feats applied plus the Spell's Tier (Tier 0 counts as {{Tier Zero Value}}). Fail, and the Spell and its Mana are lost. A Feat that does away with the concentrating action says so in its entry.

### The casting Skill

@player
Nobody chooses the Skill a Spell is cast with, with one exception.

- A Spell **your Class gave you** is cast with that Class's casting Skill, whatever Skills the Spell lists: a Wizard's is {{creatures_advancement.yaml > Classes > wizard > casting_skill}}, a Cleric's {{creatures_advancement.yaml > Classes > cleric > casting_skill}}, and the Class list names the rest. You cast with it even untrained, at Rank 0.
- A Class whose casting Skill is a whole family of Skills — a **Bard**'s Perform — is the exception. A Spell that names particular Skills of the family is cast with one of those, trained or not; any other of the Class's Spells with any Skill of the family you have trained. Among those you pick at each cast, and with no pick it is the one you are best at.
- **Any other Spell** — one from an item, a spell-like ability — is cast with the one you are best at of the Skills the Spell lists and the universal casting Skill ({{Universal Spell Casting Skills}}).

Best is the highest bonus on the Roll, an equipped instrument's or other gear's included, and then the highest Prowess (see **Skills**).

### Saves and spell attacks

@player
A Spell with a **save** is resisted by a Saving Throw in the Attribute it names — a Wisdom save, a Dexterity save. The target rolls its full Dice Cap for that save, and a Saving Throw costs neither Combat Pool nor a Reaction. A creature without Reactions (see **Combat**) — one in the middle of a Long Cast, for instance — rolls no Strength or Dexterity save: it fails it. Its other saves are rolled as always. Bonuses and Penalties cross between the two Rolls as in any opposed Check, Inherent included, so Ascendancy applies when your Tiers differ. The creature saving is the primary roller and rolls first; your casting check opposes it and keeps no Starting Successes or Starting Failures (see *Kinds of Check and the primary roller* in **Check Resolution**).

- If the target's Successes less yours reach {{Default Success Threshold}}, it has **saved** and takes the *success* result: often nothing, sometimes a lesser effect, sometimes the full effect **halved**.
- Otherwise the target has **failed** its save and takes the Spell's *fail* result.
- A *fumble* result, where the Spell lists one, replaces the fail result when the save itself **fumbled**: its own Roll came up with {{Default Fumble Threshold}} or more net failures, whatever you rolled.

Those are two questions with two answers. Whether the Spell takes hold is the save against your cast; whether the save fumbled is the save's Roll alone.

A Spell with an **attack roll** is an attack, and the target's answer to it is a **defense**, not a save: it defends as against any ranged attack — a Dodge, or a Block if it carries a shield — paying Combat Pool as usual, or stands undefended. Its Successes come off yours, and a cast that still succeeds is a hit. A Spell cannot be parried, with one exception: the strike of a Spiritual Weapon is a melee attack, and can be parried like one.

Effects an entry lists outside its save apply however the save goes. Some lasting Spells let the victim **shake them off**: on its own turn it spends the action the Spell names to save again, and success ends the effect. Unless the Spell gives you another casting Roll against it, that later save stands alone, like any unopposed Check: it succeeds on {{Default Success Threshold}} or more net Successes and fumbles on {{Default Fumble Threshold}} or more net failures.

### Spell damage

@player
A damaging Spell that states a formula uses it. One that states none deals the **default Spell damage**. Add together:

- a mod of the casting Attribute, the Attribute behind the Skill you cast with: its **Quarter Mod**, unless the Spell's entry gives the **Half Mod** or no mod at all;
- the Spell's Tier (Tier 0 counts as {{Tier Zero Value}});
- that Skill's Competency, which therefore counts for the Roll and for the damage — or, where the entry says so, the Skill's total bonus: its Competency and every other bonus on that Skill, such as an instrument's;
- your Successes: for a save Spell, your casting Roll's DoIS; for an attack-roll Spell, the Degree of Success of the hit. Where the entry says only Aces count, each Ace adds 2 and your other Successes add nothing.

Round the total down. A successful save against default damage halves it. What remains is reduced and sorted into Severities like any other damage (see **Combat**).

To **halve** a result, halve each Severity's amount separately, rounding down. A point lost to rounding drops one Severity step — Major to Moderate, Moderate to Minor — and only a leftover Minor is lost; dropped points are not halved again. Halving 1 Major, 1 Moderate and 3 Minor leaves 1 Moderate and 2 Minor.

### The Elemental Ladder

@player
Every elemental attack Spell — one series for each Damage Type — climbs the same ladder. The ladder fixes each Tier's shape, range and damage; a series adds only its own element's effects. None of them needs concentration: cast once, the Spell runs its course. The damage is the default Spell damage above, and "damage bonus" in the table means the Spell's Tier plus your Competency.

| Tier | Shape | Range | Attribute mod | After the cast |
|---|---|---|---|---|
| 0 | A ranged spell attack on one creature | Close | Quarter Mod | — |
| 1 | A ranged spell attack on one creature | Close | Half Mod | — |
| 2 | A burst on one creature and the squares around it | Medium | Half Mod | — |
| 3 | A radius, placed where you choose | Long | Half Mod | The area lingers for Rank turns: each creature that starts its turn in it takes Quarter Mod + damage bonus, with no Roll and no save. |
| 4 | A wider radius | Long | Half Mod | For Rank turns, at the start of each of your turns you roll again against every creature in the area, adding Half Mod + damage bonus. Only the first Roll allows a save. |
| 5 | Every enemy in range | Long | Half Mod | For Rank turns, you attack each enemy in range again every Round. |

How a target resists depends on the rung:

- **Tiers 0 and 1** are answered with a **defense**, and the target's Successes come off yours.
- **Tier 2**, the burst: the creature you aim at defends, but takes at least half damage whatever it rolls — half of what the cast would have dealt it undefended. Every other creature in a square touching its own, diagonals included, makes a Dexterity save for half.
- **Tiers 3 to 5**: every creature caught makes a Dexterity save, to halve the damage and to avoid the Spell's conditions.

The sizes are on the Spell list.

### Worked example — a compulsion

@player
Mira, a Wizard, casts a Tier 1 enchantment that compels its target on a failed Wisdom save. Her target is a guard.

- She pays the Tier 1 Mana cost and casts with Arcana, her Class's casting Skill, in which she has a Dice Cap of {{Minimum Dice Count + 2}} and Competency +1. The Spell is a Main Action, so she must commit at least {{Main Action Minimum}} dice; she commits all {{Minimum Dice Count + 2}}, and they leave her Combat Pool.
- Her Roll carries Competency +1, her Inherent +1 and Guidance +1 for the Spell's Tier.
- The guard rolls his full Wisdom-save Dice Cap, {{Minimum Dice Count + 1}} dice, at no cost. He has Competency +1 and Inherent +1.
- His two Bonuses cross to Mira as Penalties and cancel her own Competency and Inherent, leaving her Guidance: she rolls at TN {{Base Target Number - 1}}. Her three Bonuses cross to him, and his own two cancel all but the Guidance: he rolls at TN {{Base Target Number + 1}}. Their Inherents match, so there is no Ascendancy.
- Mira scores a DoIS of {{Default Success Threshold + 2}} and the guard a DoIS of 1, for a Degree of Success of {{Default Success Threshold + 1}}. That reaches the Default Success Threshold: the guard fails his save and is compelled.

## Area Spells

@player
A Spell with an **Area** fills a shape on the map — a line, cone, square or circle, its size counted in 5-foot squares. The Area sits on a point you choose, or is centred on a target or on you and moves with that creature. A Spell with an Area and no target affects every creature inside.

{{table: Area Shapes | label: Shape | value: How its size is counted}}

You make **one** casting Roll: one set of dice. Every creature caught makes its own save, a Saving Throw like any other, and your dice are read against each save in turn, so the same cast can take one creature and spare its neighbour. Your Bonuses cross onto every save. Each creature's cross onto your Roll for its own save alone, so your Target Number can differ from one creature to the next: the same dice may count more Successes against a weak creature than against a strong one.

An Area with a Duration stays on the map as a **Zone** (see **The Map**). Creatures inside when it appears save at once; if the Spell also lists a save for *entering* the Area or for *ending a turn* in it, the DM calls for that save when it happens. Once the Duration is up, the Zone vanishes at the start of the caster's turn.

Some Areas also **linger**, which is a rule of its own: for as long as the Zone stands, each creature that starts its turn inside it — the caster included — takes damage with no Roll and no save. The amount is fixed when the Spell is cast: the Quarter Mod or Half Mod of the casting Attribute, as the entry says, plus the Spell's Tier and the casting Skill's Competency. Only a circle or a square lingers.

## Channeling and Concentration

@player
A **Channeled** Spell lasts only while you feed it. On each of your turns you must spend a Main Action **channeling** it, or it ends as that turn ends. Its Duration is therefore the longest it can last, not a promise.

A cast is never a channel. Casting the Spell does everything the Spell does, at once, and begins a channel of its own; the cast counts as that channel for the turn. Cast the same Spell twice and you hold two channels, each kept up or let go on its own. A channel costs no Mana. It costs Combat Pool dice — never fewer than {{Main Action Minimum}} — and does only what the Spell's entry gives as its channel effect:

| The Spell channels by… | Each turn's channel… |
|---|---|
| **Firing** | …rolls its dice for the channel effect, which is not the Spell over again. Channeling Heal eases the bleeding of the creatures it healed — those and nobody else — and heals no more damage; a channel effect that is an attack attacks again, at a new target where the entry allows one. Your Combat Pool, not your Dice Cap, limits the dice. |
| **Maintaining** | …is pure upkeep, at exactly {{Main Action Minimum}} dice. |
| **Sustaining itself** | …is not needed to keep the Spell going: it runs for its whole Duration. A channel is how you use it — the strike of a Spiritual Weapon, with dice up to your casting Skill's Dice Cap. |

### Reservoirs

@player
A **Reservoir** is a store of dice or points set aside for one Ability. Its entry says what fills it and how it is spent: you **discharge** it with the action the entry names, usually a Reaction, for the effect it describes. Dice poured straight into a Reservoir are not limited by your Dice Cap; one filled by the Successes of a Check is filled by an ordinary Check, Dice Cap and all, and dice rolled out of any Reservoir obey the Dice Cap too. Most Reservoirs empty at the start of your turn.

No Spell keeps a Reservoir. A conjured shield or weapon is under your **Direct Control** instead: it blocks or strikes only when you spend your own Combat Pool dice, apart from the free blocks or attacks its entry grants each Round. A free one costs no Combat Pool — a light one rolls {{Main Action Minimum}} dice, a heavy one your Dice Cap — and you may add dice of your own to it. The Reservoir you are likeliest to meet is a bard's pool of Luck (see *Luck*).

### Losing concentration

@player
A Channeled Spell ends when a turn passes without a channel, when its Duration runs out, or when you drop it. Damage can also break it: whenever you take damage, make a **Concentration Check** for each Channeled Spell you hold — one that sustains itself included — and for a Long Cast you are in the middle of. It is a Check with the Skill the Spell was cast with, at a Circumstance Penalty equal to the Spell's Tier plus the damage taken. Fail, and the Spell ends, or the unfinished cast is lost. **Combat** calls this Check the Concentration save; despite that name it is a Skill Check, not a Saving Throw. A Bonus to Concentration Checks, such as a Feat's, counts here and for Metamagic alike.

If you **cannot act** — paralyzed, unconscious, Dying or Dead — you lose every Channeled Spell you hold at once, those that sustain themselves included, and every Long Cast you are in the middle of. You get none of them back when you can act again.

## Long Casts and Rituals

@player
An activation of a **full turn** takes all {{Main Actions Per Turn}} of your turn's Main Actions, and the Spell is resolved on that turn. A Spell whose casting time is longer than the turn it is cast in — two turns or more, or a time in minutes — is a **Long Cast**, and is cast in three steps:

1. **Begin** it with a Main Action. You pay the Mana and the casting time is settled: a random time is rolled now. Nothing else happens yet — no dice are committed, nothing is rolled, no target is chosen.
2. **Maintain** it on each of your turns after that, which takes every Main Action of the turn.
3. **Finish** it with a Main Action once its time is up; that turn needs no maintaining. Only now is the Spell resolved like any other: dice committed, the Check rolled, targets chosen, their saves made. The Mana is not paid again.

A time in **turns** counts your own: the turn you begin on, the turns between, and the turn you finish on, so a Spell of two turns is begun on one turn and finished on your next. Outside a fight there are no turns to count, and such a Spell is simply cast. A time in **minutes** runs on the clock, in a fight and out of one. While a fight lasts you maintain it turn by turn; outside one nothing is owed.

While you are casting you take no other action and you have no Reactions: no Defensive Action, and a Strength or Dexterity save is failed without a Roll. The cast is lost — no effect, and the Mana is gone — if a turn of yours after the first ends with it neither maintained nor finished, if you fail a Concentration Check for damage, if you cannot act, or if you choose to stop. A turn that leaves you fewer Main Actions than usual cannot maintain it.

A **Ritual** lets a Creature cast a Spell it does not have as an Ability, and is the only way to cast one that no Class spellcasting, spell-like ability or item gives you. Rituals are kept inscribed in a Ritual book. To draw the circle for one of its Spells you must carry the book, be of the Spell's Tier or higher, and hold the Feat **Ritual Casting** for a Skill that Spell is cast with, whatever your Classes. A Wizard and an Arcane Trickster hold it for Arcana from level 1; anyone else takes it as a Feat of that Skill. The Spells in the book are Rituals to draw, never Spells to cast outright.

Invocation has no such Feat. Its Rituals are a Cleric's alone, by **Sacred Rites**, which needs no book: it covers every Spell that can be cast with Invocation, up to the Cleric's own Tier.

Drawing the ritual circle costs gold and time set by the Spell's Tier — the **Ritual** table below, in gold and in minutes — and lets you cast that Spell once, at its normal activation time, Mana cost and any other cost. The casting consumes the circle. Even the quickest circle takes many Rounds to draw: a Ritual is never the work of a turn.

{{table: Ritual | index: Tier | label: Drawing the circle}}

## Spells from Items

@player
A Spell packed into an item can be used by anyone, caster or not: the item supplies the Spell. You cast it with the Skill you are best at of those the Spell lists and the universal casting Skill ({{Universal Spell Casting Skills}}), as you do any Spell no Class gave you (see *The casting Skill*), and nobody picks. A Spell you also have from a Class is cast as that Class casts it.

{{table: Item Forms | label: Form | value: What it is}}

- **Which Spells.** Any Spell can take these forms: {{Universal Item Forms}}. The other forms hold only the Spells whose entries list them.
- **Mana.** A Wand's Spell is yours to cast while the Wand is equipped, at the Spell's usual Mana cost, and the Wand is never used up. Every other form costs no Mana and is used up.
- **A Potion** takes effect on its drinker. Drinking it is always a Main Action, whatever its Spell's activation time, and never a Long Cast. Its Spell is cast at a Rank never below the Potion Minimum Rank — {{Potion Minimum Rank}}, worked from the Potion's Tier (Tier 0 counts as {{Tier Zero Value}}; round down) — so whoever drinks it, the Spell lasts and reaches at least that far. The casting Roll still uses the drinker's own Dice Cap and Competency. If the Spell is Channeled, the drinker holds the channel and channels it on themselves; a second Potion is a second channel.
- **A Scroll** is never less than a Main Action to read, and takes its Spell's casting time when that is longer: a Long Cast from a Scroll is begun, maintained and finished like any other, and the Scroll is used up as the cast begins. A Scroll has no minimum Rank.
- **The dice** of a Potion or a Scroll start at {{Main Action Minimum}}, whatever action its Spell is normally cast with: a Bonus Action or Reaction Spell becomes a Main Action on your own turn.

The item's Tier decides which version of a series it holds. Prices are in the **Equipment** chapter.

## Magic Toxicity

@player
Magic that pours energy into a body leaves **magic toxicity** behind (see **Magical Tier** and **Conditions**). Potions and Oils always add it, on top of whatever their Spell adds — more for a higher-Tier item, and more again when the item's Tier is above the drinker's. A Spell adds it when its entry says so, which chiefly means healing and restoring Mana; the toxicity goes to the creature that receives the magic. Scrolls and Wands add nothing of their own.

What happens next depends on the magic. An **Oversaturated** creature, one whose magic toxicity has reached its Toxicity Threshold, gets no healing and no Mana from magic: a healing Spell, a Potion or an Oil restores nothing (a healing Spell does not slow its bleeding either) and adds no toxicity. Every other magical effect still lands on it, a Ward's Temporary Hit Points included. **Harmful** magic is never refused, but a creature that makes its Save against it takes none of its toxicity. Either way, every point that lands above the Threshold is dealt as Charisma Ability Damage. A Spell is harmful if it has an attack roll or deals damage, and beneficial otherwise, unless its entry says differently.

## Talents

@player
A Talent's entry reads like a Spell's — activation time, range, target, duration, sometimes a save — but it has no School, and it costs Mana only when its entry says so. Using an active Talent in a fight costs Combat Pool dice equal to the Action Minimum of its action ({{Main Action Minimum}} for a Main Action, {{Bonus Action Minimum}} for a Bonus Action, {{Free Action Minimum}} for a Free Action) plus its Mana. If it calls for a Roll, you choose dice as for a Spell and those dice are the cost instead.

Some Talents carry a **required condition** and work only while you are in that state — a barbarian's fiercest tricks only while raging.

### Triggers and Reactions

@player
A **triggered** Talent takes no action. It fires during your own action when its Trigger happens — you attack, your attack hits, you roll a 1, you make a kill — and adds what its entry says: extra dice, extra damage, a reroll, a condition on the target. Further requirements (the target must be Flatfooted, the attack must be a bite) are in its description, and the DM rules on whether they are met.

A **Reaction** is used during another creature's Main Action, and a creature gets one Reaction per Main Action. A Reaction that rolls dice pays for them from the Combat Pool, at least {{Reaction Action Minimum}}; one that rolls nothing costs only its Mana.

### Channel Divinity

@player
**Channel Divinity** is a Cleric's family of Talents, granted by deity and domains (see **Characters**). Each use costs Mana — the deity's own channel more than the rest — and any Roll it calls for uses Invocation. For a channel that fires on a table, roll the dice you spend for **Channel Successes**, then roll on the table: the Channel Successes scale the entry, and the DM applies it.

Kesser's Gambit rolls on the Kesser Reversal Table:

{{table: roll_tables.yaml > Kesser Reversal Table > entries | columns: name=Result, effect=What happens | label: Roll}}

### Luck

@player
**Luck** rerolls dice, and its main source is a bard. **Magical Performance** — a Main Action, its Mana and a Perform check — puts one point of Luck in the bard's own pool for each Success, where it lasts until the start of the bard's next turn. **Bardic Inspiration** is the Reaction that spends it: on a single Roll by another creature, from one point up to the number of dice in that Roll, committed **before** the Roll is thrown. Each point rerolls one die in that creature's favour by the Reroll rules of **Dice Resolution** — 1s first, then other dice that failed, never a Success. A bard with **Unsettling Words** can spend the pool against a Roll instead: Aces are rerolled first, then other Successes. No die is rerolled twice.

Only one creature can inspire a given Roll, and only one can unsettle it. When a Roll is both inspired and unsettled, the two cancel and the difference applies: three points of inspiration against one of unsettling leave two points of Luck.

If the Perform check comes out below zero, the DM gains that many points of Luck instead, to spend the same way until the fight ends.

## Bonus Types

@player
Every Bonus and Penalty an Ability grants has a **Bonus Type**, and the stacking rule of **Dice Resolution** applies: of each Type, only your largest Bonus and your largest Penalty count.

{{table: Bonus Types List | label: Bonus Type | value: Comes from}}

Most Spell buffs and magical gear grant Guidance, so the larger wins rather than both adding. Bonuses are not only to Target Numbers: Abilities also grant typed Bonuses to Speed, damage reduction, damage resilience, saves and Attributes, which stack by the same rule.

## For the DM — Adjudicating Magic

@implementation
Most magic resolves by the numbers above; some is left to you.

- **Effects in words.** Charms, compulsions, illusions, magical darkness and mist describe what they do rather than count it. You decide what a failed save means in the scene.
- **Triggers and Areas.** You rule on whether a Trigger's conditions are met, on whether a move counts as entering an Area that stays on the map, and on which creatures a Spell aimed at *all* reaches.
- **Tables.** When an Ability rolls on a table, the die picks the entry and you apply it.

## What lives in the next chapter

@player
Spells last for turns, minutes, hours and days, and a Ritual's circle takes time to draw. The next chapter, **Time and the Calendar**, sets out how the game measures all of it, from the {{Round Length}}-second Round to the months of the year.

## Common types

### Catalog Ability

The schema for entries in `spells.yaml` and `talents.yaml`. Looked up by display name (the key in the YAML file).

| Field | Type | Required | Description |
|---|---|---|---|
| `type` | enum | yes | `spell` or `talent`. |
| `tier` | int or list of int | conditional | Required for Spells (the Spell's intrinsic magical density). Optional for Talents — when omitted, the using Creature's Tier supplies the value at evaluation time. A list indicates a Tier-axis Variant. Tier 0 → {{Tier Zero Value}} in formulas. |
| `aspects` | list of string | no | An Aspect-axis Variant. Mutually exclusive with a list `tier`. |
| `school` | string | spell only | Key into `Spell Schools`. Rejected on Talents. |
| `subschool` | string | — | Key into `Spell Subschools`; must belong to `school`. Written "resonance (illusion)". |
| `free_attacks` / `free_blocks` | `{ per_turn:, kind: }` / `{ per_round:, kind: }` | — | Free attacks (a conjured weapon) per the caster's turn, or blocks (a conjured shield) per round. `per_turn` / `per_round` is a count or `all`; `kind` is `light` (Main Action Minimum dice) or `heavy` (the Dice Cap). The caster may supplement one with Combat Pool dice. |
| `activation_time` | string | no | Action Alias, Real-Time Alias, `"<N> turns"`, `"<N> minutes"`, or a random time such as `"3d10 minutes"`. **Default `main`** when omitted on a Spell or Talent without a `trigger`. |
| `range` | string or int, or a list of them | no* | A named Range (e.g. `Close`), a bare integer in feet, or an inline per-rank Formula declared on the Spell (e.g. `"50*rank"`). A list is parallel to the Variant Axis: one range per Variant. *Optional when `trigger` is present.* |
| `target` | string | no | `"self"`, `"object"`, an integer string, or a Formula. **Optional.** A Spell with an `area` and no `target` affects every creature in the area. A Spell with both `target` and `area` uses the named target as the area's anchor (when the Area's `anchor` is `target`). A Spell with `target` only and no `area` directly names creatures or an object. |
| `alt_target` | `point` / `object`, or a list of both | no | The Spell may be aimed at a creature (its `target`, with its `save`) **or** at a point (its `area` placed on the Map) or an object. Aimed at a point or an object it has no Save and rolls nothing: its caster pays its Mana and the Action Minimum in Combat Pool dice, and its Area catches whoever is in it with no Save. On an object, its Area is placed where the object is, and the DM moves it with the object (Improved Silence). `null` on a Variant Override takes it away (Gag). |
| `requires_willing` | bool | no | Default `false`. When `true`, the Ability only affects willing targets; unwilling targets are unaffected even if no save is offered. Implicit `true` for `target: self`. |
| `save` | list of Save Spec | no | **Default `[]`** (no save) when omitted. |
| `attack_roll` | bool | no | Default `false`. |
| `trigger` | Trigger Spec | no | Presence makes the Ability fire during another action; see Triggers below. |
| `damage_type` | string | no | Key into the damage_types catalog. Required when any damage Effect omits explicit Severity. |
| `threshold` | non-neg int | conditional | Required when `damage_type: physical`; rejected otherwise. |
| `damage_mod` | `none` / `quarter` / `half` | no | Which mod of the casting attribute the Spell adds to its default damage (none, Quarter Mod or Half Mod). Absent means Quarter Mod. Kept out of the description. |
| `damage_bonus` | `competency` / `skill_total` | no | What the casting Skill adds to default damage: its Competency (default), or its total bonus — Competency plus every other bonus on that Skill (an Item's, like magic drums on Perform: Percussion). |
| `damage_successes` | `successes` / `aces` | no | What the casting check adds to default damage: 1 per Success (default), or 2 per Ace and nothing for other Successes. |
| `effects` | list of Effect | no | Unconditional Effects — apply regardless of save. |
| `luck_grant` | `check_successes` | talent only | The Ability rolls a check with its `skills` and puts 1 Luck per Success in the user's own Luck pool, held until the start of the user's next turn (Magical Performance). Negative net Successes give the DM that much Luck instead. |
| `effect_hash` | dict | no | Named values referenced from `description` and Effect strings. |
| `channel` | Channel Block | no | Presence makes the Ability a Channeled Ability. |
| `reservoir` | Reservoir Block | no | Presence gives the Ability a Reservoir. Required when `channel.mode` is `reservoir`. |
| `prerequisite` | string | no | Catalog Ability name of a lower-Tier Spell this Spell is based upon. The prerequisite Spell must sometimes be learned before this one can be. |
| `advanced` | bool | spell only | Default `false`. An advanced Spell is learned only by a Class whose `spell_selection` declares `advanced: true` (see `creatures_advancement.yaml`). Set in a Variant Override, it marks that version alone. |
| `inherits_from` | string | no | Catalog Ability name of a parent Ability whose fields seed this entry's defaults. The Abilities module resolves a child by starting with the parent's resolved Ability, then shallow-overriding with the child's declared fields. Used for talent families. |
| `mana_cost` | integer | no | Default `0`. Mana spent on activation (Talents only — Spells use the per-Tier Mana Cost table in `abilities_config.yaml`). |
| `required_condition` | string | no | Names a Condition the user must currently hold for this Ability to be available. Combat surfaces the Ability only when the Creature has the named Condition active. Example: `rage` for talents that only function while raging. |
| `duration` | string, or a list of strings | no | Free-form. A list is parallel to the Variant Axis: one duration per Variant. |
| `description` | string | no | Free-form; `{name}` and `{aspect}` substitution. |
| `description_prefix` | string | no | Text shared by every Variant, written once. The resolved description of a Variant is `description_prefix`, a space, then the Variant's `description`. |
| `description_end` | string | no | Text shared by every Variant, written once, appended after the Variant's `description` with a space between. |
| `roll_table` | string or list of string | no | Name, or names, of tables in `roll_tables.yaml`. On a Talent the table is rolled when the Ability fires. On a Spell, its caster rolls the tables once per Success of the casting check as the cast is committed, each table in the order named (Hearsay: for each spirit drawn, *Town Spirits* and then *Spirit Interests*) — `../encounter/encounter_design.md` → *Roll Tables of a Spell*. What one such draw is called when the players are told how many were made is `Roll Table Draw Names`, keyed by the Spell's first table. |
| `skills` | list of string | no | Keys into `Casting Skills List`. **Default `[arcana]`** when omitted. |
| `items` | list of string | spell only | Keys into `Item Forms`. **Default `[]`** when omitted. Rejected on Talents. Universal forms appended at lookup unless `item_only`. |
| `item_only` | bool | spell only | Default `false`. Suppresses universal item form appending. Rejected on Talents. |
| `polarity` | enum | spell only | One of `positive` or `forced` — the Spell's Toxicity Source Kind (see `../conditions/conditions_design.md`). `positive` marks a beneficial Spell (cure, buff, voluntary attunement) whose Magic Toxicity is subject to the Toxicity Block; `forced` marks a harmful or involuntary Spell whose Toxicity always applies. **Optional** — when omitted it is inferred at resolution time (`forced` when the Spell has `attack_roll: true`, a `damage_type`, or a damage Effect string; `positive` otherwise). Rejected on Talents. |
| `area` | Area | no | Turns the Ability into AOE. |
| `properties` | list of string | no | Keys into `Properties`. |
| `prefix`, `suffix`, `name` | list of string \| null | no | Per-Variant name parts. Parallel to the Variant Axis. |
| `variant_overrides` | list of (dict \| null) | no | Sparse per-Variant overrides. |
| `modifiers` | list of Modifier Entry | no | Always-On Modifier read-through. See Operations. |
| `target_escape_save` | Target Escape Save | no | When present, the Ability's target may spend the indicated action on its own turn to attempt a new save; success ends the effect early. |
| `grants_equipment` | list of string | no | Equipment IDs the Ability grants to the Creature. Used by the Natural Attack Talent and similar; the granting Class or Race fills in the list. Schema defined here; aggregation and weapon lookup are deferred to the Equipment domain. |

### Defaults

The loader applies these defaults to a Catalog Ability that does not declare the field:

- `activation_time` → `main`
- `skills` → `[arcana]`
- `items` → `[]`
- `save` → `[]`
- `requires_willing` → `false` (or `true` if `target: self`)

Authors should omit a field when the default applies. The lookup result always carries the resolved (defaulted) value.

**Universal Item Forms are appended automatically.** Spells do not need to list `scroll` and `wand` in their `items` field — they are added at lookup time (unless `item_only: true`). List only non-universal item forms (`potion`, `oil`).

### Modifier Entry

Field on a Catalog Ability or on an entry in `modifier_abilities.yaml`. Shape:

| Field | Type | Description |
|---|---|---|
| `target` | string | What the bonus applies to (`speed`, `attack`, `perception`, etc.). The target vocabulary is owned by the consuming domain (Combat, Equipment, etc.) — Abilities does not police it. |
| `type` | string | Bonus Type Name — must name an entry in the `Bonus Types List` config. Validated by Abilities at load time. |
| `descriptors` | list of string | Optional scope tags. Free-form. |
| `add` | signed number or Formula | Value to apply. May be a Formula of `level` / `tier` / `caster_tier`. Abilities returns Formulas verbatim; consumers evaluate. |

The Abilities module validates `type` against the `Bonus Types List` and returns the Modifier Entry verbatim. Aggregation across Abilities, type-stacking rules, and Formula evaluation against the Creature's level happen in Creatures and Combat.

A Spell's own `tier` in an `add` Formula is the `tier` its Effect Hash reads (*Effect Hash resolution*): Tier 0 counts as {{Tier Zero Value}}, so a bonus written on `tier` is halved, not lost, at Tier 0.

### Save Spec

| Field | Type | Description |
|---|---|---|
| `attribute` | enum | One of `none`, `str`, `dex`, `con`, `int`, `wis`, `cha`. |
| `condition` | enum or absent | `on_fail` or `on_fumble`. Absent means unconditional. |
| `save_target` | enum | Who rolls the save. Default `target` (the Ability's named target). Other values: `observers` (creatures who perceive the effect), `area_creatures` (every creature in the Ability's `area`), `caster` (the caster rolls). |
| `<outcome_key>` | Effect string | One entry per Save Outcome Key — `fail` (required), `success` (optional), `fumble` (optional). |

An Effect string is one of:

- `"0"` — no effect on that outcome.
- An Effect Name from `../conditions/conditions_effect_names.yaml`.
- A damage Formula (per the rules in *Damage Object*).
- The directive `halved` — the spell's full output is halved per the *Halved Effect* rule below. Useful when a successful save reduces but does not negate the spell's output.

**Halved Effect.** When a Save Outcome's Effect is `halved`, the consuming domain applies a cascading downgrade to the spell's outputs (damage, healing, and named effects whose `amount:` is numeric). The cascade halves each Severity's *original* count separately — downgraded amounts are never halved a second time.

For each Severity from Major down to Minor:
1. Divide the original count by 2, rounded down. Keep the quotient at this Severity.
2. The remainder (if any) downgrades by one Severity step (Major → Moderate → Minor → discarded).
3. Add the downgraded remainder to the next-lower Severity's *added* tally (not its original count, which is halved separately in the next iteration).

**Worked example:** starting 3 Minor, 1 Moderate, 1 Major.
- Major (1): halves to 0 with remainder 1. Remainder downgrades — adds 1 Moderate.
- Moderate (original 1, ignoring the added Moderate from Major): halves to 0 with remainder 1. Remainder downgrades — adds 1 Minor.
- Minor (original 3): halves to 1 with remainder 1. Remainder is below Minor — discarded.
- Combine: Minor = 1 (halved) + 1 (from Moderate downgrade) = 2. Moderate = 0 (halved) + 1 (from Major downgrade) = 1. Major = 0.
- Final: 2 Minor, 1 Moderate, 0 Major.

### Target Escape Save

| Field | Type | Description |
|---|---|---|
| `action` | string | Activation Time string for the action the target spends on its own turn. |
| `attribute` | enum | Save attribute the target re-rolls. One of `str`, `dex`, `con`, `int`, `wis`, `cha`. |

Resolution is caller-side: Combat presents the option to the target on its turn, whatever the effect takes away from that turn, and it is then the only action the turn offers a target that cannot otherwise act (`../encounter/encounter_design.md` → *A Creature that cannot act is skipped, not passed over*). On success, the effect ends.

### Channel Block

Presence of a Channel Block makes a Catalog Ability a Channeled Ability. The Combatant spends a Main Action on it each of their turns (the cast itself counts as the first such channel) or the spell ends. Reservoir-mode Channeled Abilities require a Reservoir Block (see below) — the Channel Block does not duplicate Reservoir mechanics.

| Field | Type | Default | Description |
|---|---|---|---|
| `mode` | enum | required | One of `fire`, `reservoir`, `maintain`, `auto`. See per-mode notes below. |
| `apply_on_cast` | bool | `false` | Controls whether the channel/discharge effect fires on the initial cast. When `true` in **fire** mode: the cast fires the channel effect (using the cast's dice). When `true` in **reservoir** mode: the cast fires the Discharge effect once using the cast's dice — the Reservoir is **not** filled by the cast. When `false`: the cast applies only the spell's top-level effect (if any); the channel/discharge effect waits until the first subsequent channel. Examples: Heal's `apply_on_cast: true` (heal damage from top-level + reduce bleeding from channel — both fire on cast); Create Illusion's `apply_on_cast: false` (cast resolves the save against the illusion; subsequent channels handle DM-adjudicated alterations). |
| `retarget` | bool | `false` | Whether the channel may pick a new target each turn (fire-mode spells with a single target). |
| `description` | string | absent | Free-form description of what the channel does each turn. |
| `attack_roll` | bool | `false` | When `true`, the channel resolves as an attack roll using the channeled dice. (fire-mode only.) |
| `save` | list of Save Spec | empty | Save Specs evaluated against the channel effect. (fire-mode only.) |
| `effect_hash` | dict | empty | Channel-effect values. Namespaced separately from the top-level `effect_hash`. |

**Channel Mode notes:**

- **fire**: each turn's channel fuels the spell's effect directly. The channeled dice serve as the Roll (when `attack_roll` or a Save is involved) or drive the effect formula (e.g. Heal's bleed reduction scales with successes on the casting check). Channel dice are Main Action Minimum to Combat Pool Remaining; the Dice Cap does not apply, because the dice are poured straight into the effect rather than rolled as a skill Check.
- **reservoir**: each turn's channel fills an associated Reservoir Block. With `fill.source: channel_dice` the channeled dice are poured into the Reservoir (Dice Cap does not apply, as in *fire*). With **`fill.source: check_successes`** (Bardic Inspiration) the channel instead rolls a real **skill Check** — each Success fills the Reservoir — so the dice **are** bounded by that skill's **Dice Cap** (Main Action Minimum up to `min(Dice Cap, Combat Pool Remaining)`). The Reservoir is consumed by its Discharge.
- **maintain**: channel is upkeep only. No fueled effect, no Reservoir. Channel always costs exactly Main Action Minimum dice. The spell's text and the DM resolve what the maintained effect looks like.
- **auto**: the cast conjures the effect and it self-sustains — no Main Action channel is required each turn to keep it. On any turn the caster may spend a Main Action to channel it (Spiritual Weapon: an attack spending {{Main Action Minimum}} Combat Pool dice up to the casting skill's Dice Cap). The spell ends when its declared `duration` expires or Concentration breaks. A Reservoir Block is optional; when present the cast fills it (`reset: persistent`).

### Reservoir Block

Presence of a Reservoir Block gives a Catalog Ability a Reservoir — a tagged counter filled from a configured source and consumed by a Discharge. Reservoirs may appear on Channeled Abilities (paired with `mode: reservoir` or `mode: auto`) or on standalone Abilities like Talents (e.g. Bardic Inspiration).

| Field | Type | Default | Description |
|---|---|---|---|
| `fill.source` | enum | required | How the Reservoir gains amount. `channel_dice` (per-channel dice add to the Reservoir, used by channeled spells; Dice Cap does not apply) or `check_successes` (each Success on a designated Check adds one — the dice are a real skill Check, so they obey that skill's Dice Cap). *(configurable)* |
| `fill.ratio` | int | `1` | Multiplier applied to the Fill Source's input. Shield of Faith uses 1; ratios above 1 grant amplification (n channeled dice → ratio × n Reservoir). |
| `reset` | enum | `per_turn` | When the Reservoir resets to zero. `per_turn` (default) resets at the start of the holder's turn; `persistent` never resets and ends only with the owning Ability. Auto-mode Channeled Abilities use `persistent`. |
| `discharge` | Discharge | optional | Defines how the Reservoir is spent. Omitted for auto-mode reservoirs (whose amount drives a per-turn effect without being consumed). |

**Discharge**:

| Field | Type | Default | Description |
|---|---|---|---|
| `action` | enum | required | Action category for the Discharge — `bonus`, `reaction`, `free`, or `main`. |
| `amount` | int or range | `"{{Reaction Action Minimum}}..dice_cap"` | The amount of Reservoir consumed per Discharge. May be a fixed integer or a range. The default `"{{Reaction Action Minimum}}..dice_cap"` lets the caller spend anywhere from Reaction Action Minimum dice up to the Dice Cap. Fixed amounts (e.g. `1`) are valid for Abilities where each Discharge costs a constant. |
| `description` | string | absent | What the Discharge does. May reference the chosen amount via `{amount}`. |
| `attack_roll` | bool | `false` | Whether the Discharge resolves as an attack roll. |
| `save` | list of Save Spec | empty | Saves evaluated on the Discharge effect. |
| `effect_hash` | dict | empty | Discharge-effect values. May reference `{amount}`. |

A Reservoir Discharge with `amount: "X..dice_cap"` follows the normal Dice Cap rule when the discharge produces a Roll — Dice Cap caps the spend just like any other Roll. Channeling itself (filling the Reservoir) is the exception to Dice Cap; spending from a Reservoir is not.

### Area

| Field | Type | Default | Description |
|---|---|---|---|
| `shape` | enum | required | `line`, `cone`, `square`, `circle`. *(configurable)* |
| `size` | non-neg int or Formula | required | In 5-foot squares. Never feet. May be a Formula string (e.g. `"rank"`, `"8*rank"`) resolved against `rank` and floored at cast time, the same way `range` and `target` scale. |
| `anchor` | enum | `point` | Where the area is centered. `point` (caster designates a point at cast time), `target` (centered on and moves with the Ability's named target), `caster` (centered on and moves with the caster). |
| `on_enter` | Save Block | null | Save Block applied to any Creature that enters the Zone after cast. Becomes the `on_enter` trigger of the Conditions Zone Effect when the spell creates a Zone. |
| `on_end_of_turn` | Save Block | null | Save Block applied to any Creature that ends a turn inside the Zone. Becomes the `on_end_of_turn` trigger of the Conditions Zone Effect. |
| `suppress` | enum | absent | `silence`, `items`, `spells` or `magic`. The Zone holds the magic of whoever stands in it, each level all the ones before it too (`../encounter/encounter_design.md` → *Suppressed magic*). The Silence series. |
| `linger` | enum | absent | `quarter` or `half`. The Area keeps hurting: each Creature that starts its turn inside the Zone takes that mod of the casting attribute + the damage bonus, with no roll and no save (`../encounter/encounter_design.md` → *Lingering Areas*). A circle or a square only. |

The top-level `save:` block on a spell with an `area:` doubles as the Zone's `on_create` trigger — fired on cast for every Creature already inside the Zone. The spell-domain casting routine calls Conditions' *Create Zone Effect* with the three triggers (on_create from the top-level save, on_enter, on_end_of_turn) and the area geometry; Atlas and Conditions own the Zone's lifecycle from there.

### Trigger Spec

| Field | Type | Required | Description |
|---|---|---|---|
| `on` | enum | yes | Action-name events (`attack_check`, `attack_action`, `on_hit`) fire during the Creature's own action of that name or class. Event-name triggers (`on_kill`, etc.) fire on a specific occurrence. *(configurable)* |
| `condition` | string | no | Scope tag referenced against Combat's `Trigger Conditions` catalog. Unknown values produce a load-time warning and never fire at runtime. |
| `effect` | Trigger Effect | yes | Structured one-shot outcome. |

### Trigger Effect

| Field | Type | Description |
|---|---|---|
| `kind` | string | Outcome shape. Recognized today: `bonus_dice` (adds dice to the triggering Roll), `bonus_damage` (adds damage to the triggering attack after it lands; carried by abilities like Sneak Attack), `scale` (a scaling adjustment to the Roll, e.g. reroll a die), `ui_reveal` (Combat surfaces the option to the DM without auto-firing), `invoke_named_effect` (the consuming domain applies a named effect from `../conditions/conditions_effect_names.yaml`). |
| (kind-specific) | — | Further fields depending on `kind`. The Abilities module does not interpret them. |

### Damage Object (deferred damage)

Returned from Effect classification when an Effect is a damage expression.

```
{
  kind: 'damage',
  formula: '<expr>',
  damage_type: <string|null>,
  severity: <string|null>,
  context: { rank, tier, ...effect_hash }
}
```

`severity` is the explicit per-Effect Severity if the string had one, otherwise `null` — leaving lookup of the default to the consumer, since the damage_types catalog isn't an Abilities-module dependency at evaluation time. The caller later supplies `success`, `critical`, and `attribute` to evaluate.

### Effect Classification Result

One of:
- `{ kind: 'none' }` — for the literal strings `"0"` and `"none"`.
- `{ kind: 'effect', name: '<string>' }` — for any other non-damage string.
- A Damage Object — for damage expressions.

## Public entry points

### Look up a Catalog Ability by name

Input: ability name (display string), optional `axis_index` (default 0).

Returns the resolved Variant at `axis_index`:
- Inheritance resolved (if the Ability declares `inherits_from`, the parent's resolved Ability is the base and the child's declared fields shallow-override it). The parent itself is resolved first, recursively. The parent's name is not inherited: a child that declares no `name` is named by its own key. Circular inheritance is a configuration error.
- Variant Overrides applied.
- Effect Hash resolved against the merged Ability.
- Variant name constructed.
- `{name}` and `{aspect}` substitution performed on `description` and Channel Block `description`.
- Universal Casting Skills appended (Spells only).
- Universal Item Forms appended (Spells, unless `item_only`).

Out-of-range `axis_index` is an error. Looking up a name that doesn't exist returns null.

### Look up a Stateful Ability by name

Returns `{ name, description }` from `stateful_abilities.yaml`, or null. Carries no schema — Conditions owns behavior.

### Look up an Always-On Modifier Ability by name

Returns `{ name, description, modifiers }` from `modifier_abilities.yaml`, or null. Modifier values are returned verbatim; Formulas in `add` are deferred.

### Resolve a Catalog Ability's range

Input: the Catalog Ability and an optional per-cast `reach`.

Returns range in feet:
- A bare integer `range` is returned as-is.
- A named Range is looked up in `Range Formulas` and evaluated against `rank` and the caller's `reach` (defaulting to `Default Reach Feet`).
- Any other string is treated as an inline Formula declared on the Spell and evaluated against `rank` and `reach` (and floored). This is for one-off per-rank ranges (e.g. `"50*rank"`) that don't warrant a shared named Range. A string that is neither a known Range nor an evaluable Formula (a typo'd Range name) is a load-time validation error.

### Resolve a Catalog Ability's activation time

Returns a structured activation result rather than a single number, since Action-aliased and Real-Time-aliased activations are not directly comparable:

```
{ kind: 'action', alias: <name>, value: <number> }      # Action Alias
{ kind: 'real_time', alias: <name>, minutes: <number> } # Real-Time Alias
{ kind: 'turns', turns: <number> }                      # "<N> turns"
{ kind: 'real_time', minutes: <number> }                # "<N> minutes"
{ kind: 'turns', turns: <most>, dice: '<N>d<M>' }       # "<N>d<M> turns"
{ kind: 'real_time', minutes: <most>, dice: '<N>d<M>' } # "<N>d<M> minutes"
```

Aliases are looked up in `Action Aliases` and `Real-Time Aliases`. `"<N> turns"` and `"<N> minutes"` strings are parsed directly. A random time (`"3d10 minutes"`, for Spells whose spirits arrive on their own schedule) carries its dice, and the most they can come to as its length until it is rolled. Combat rolls it as the cast is begun (`../encounter/encounter_design.md` → *Long Cast*). Conversion between turns and wall-clock minutes is owned by Combat / Timekeeping — the Abilities module never converts; callers who need both ask Combat for turn duration when they want one in terms of the other.

The `value` field on an Action result is a categorical label, not a duration. Combat maps it to an action category.

### Resolve a Catalog Ability's target

Returns `'self'` or a non-negative integer count. Formula strings evaluate against `rank` and the Effect Hash. A target count of zero means the Ability has no valid targets and cannot be cast.

### Resolve an Area's size

Input: an Area `size` value and a `rank`. Returns a concrete non-negative integer count of 5-foot squares: a bare integer (or numeric string) is returned as-is; any other string is a Formula evaluated against `rank` and floored. Returns `null` when the value is missing or the Formula references an unbindable name, so the caller can fall back rather than crash. The casting pipeline resolves the size before handing the footprint to Atlas (which requires an integer).

### Resolve a Spell for item consumption

Input: a Spell name and the consumed Item's `tier`.

Returns the consumption view the Equipment domain routes at *Consume Item* time, or null for an unknown name:

```
{ effects: [ { <effect-key> => value }, ... ],
  polarity: 'positive' | 'forced' }
```

`tier` selects the Variant on a Tier-axis Spell (the Variant whose Tier matches the Item, falling back to the nearest in-range index); it is ignored on a single-Variant or Aspect-axis Spell. The Spell is resolved to that Variant, then its consumption-relevant outputs are flattened into the `effects` list. Each entry carries one of these keys:

- `minor_damage` / `moderate_damage` / `major_damage` — Severity-keyed magnitudes drawn from the resolved Effect Hash. The sign follows polarity: a `positive` (cure) Spell emits **negative** magnitudes (Equipment routes them to *Apply Heal*); a `forced` Spell emits **positive** magnitudes (routed to *Apply Damage*). All Severity keys present on one Variant share a single Effect Hash entry.
- `temp_hp` — a Ward magnitude from the Effect Hash.
- `mana` — a Mana-restore magnitude from the Effect Hash.
- `damage` — `{ amount, type }` from an explicit damage Effect string. The amount is the Effect's Formula evaluated with the Effect Hash plus `rank = 0` and the Variant's Tier; the damage-only variables `success` / `critical` / `attribute` default to `0` (a consumed Item rolls no casting check). An Effect string whose Formula still references an unbound name is skipped rather than raising. `type` is the Spell's Damage Type, omitted when it has none.

`polarity` is the Spell's `polarity` field when declared, otherwise the inferred value (see the field table). A Spell with no consumption-relevant Effects — e.g. a pure attack Spell whose damage is computed implicitly by Combat — returns an empty `effects` list and still reports its polarity.

This entry point is a convenience view layered on the standard lookup pipeline; it adds no new resolution rules beyond selecting the Variant and projecting its Effects into the Equipment-facing shape.

### Is a Spell Item-Only?

Input: a Spell name. Returns the Spell's `item_only` flag as a boolean — `false` for an unknown name or a Spell that does not declare it. Equipment's *Is Item-Only?* delegates here so UI surfaces can suppress non-item invocation paths without depending on Abilities directly.

### Get an Ability's Trigger

Input: ability name. Returns the Trigger Spec verbatim, or null if the Ability has no `trigger` field (or isn't a Catalog Ability). The Abilities module does not evaluate the Trigger.

### Get an Ability's Modifiers

Input: ability name, optional `source: 'class' | 'race'`. Returns the `modifiers:` list from the Ability's entry — across Catalog Abilities, `modifier_abilities.yaml`, and any other Ability flavor that carries `modifiers:`. Returns an empty list if none.

### List Catalog Abilities by Type / School

Returns Catalog Abilities matching the given `type` and/or `school` filter. Filters on un-resolved Ability data; does not iterate Variants.

### Classify an Effect string

Input: an Effect string and the context Effect Hash. Returns an Effect Classification Result. For damage expressions, parses the optional inline Severity and constructs a Damage Object with the appropriate context.

### Evaluate a deferred Damage Object

Input: a Damage Object and the caller-supplied `success`, `critical`, `attribute`. Returns the integer damage. Negative values clamp to 0.

The `success` / `critical` semantics are caller-defined: defender's save results inside a Save Outcome, caster's casting-roll results inside an Unconditional Effect.

### Resolve the Channel Block

The Channel Block has its **own Effect Hash, namespaced separately** from the top-level — the two never share variable names at evaluation time. Resolution mirrors the top-level lookup path: apply Variant Overrides to the block's fields, resolve the block's Effect Hash, substitute `{name}` and `{aspect}` in the block's description.

The Channel Block's `attack_roll` and `save` (in fire mode) and the Discharge's `attack_roll` and `save` (in reservoir mode) are **independent** of the Ability's top-level versions.

**Rule: a Channeled Ability ends when channeling stops.** Any Catalog Ability with a Channel Block (fire / reservoir / maintain modes) terminates at end-of-turn on any turn where the caster did not spend a Main Action channeling it. The `duration` value is the **maximum** time the effect can be sustained, not a guaranteed duration. Auto-mode is the exception: the cast fills the Reservoir, and the spell self-sustains for its full `duration` without needing per-turn channeling.

**Rule: a caster who cannot act channels nothing**. Paralyzed, unconscious, Dying or Dead, the caster loses every Channeled Ability it holds at once, auto-mode included, and every Long Cast it is in the middle of, and gets none of them back when it can act again ([encounter_design.md](../encounter/encounter_design.md) → *Concentration enforcement*).

### Elemental Ladder

Every elemental attack Spell (one per damage type) shares this ladder. The ladder fixes shape, range and damage; each Spell adds only its element's own effects. None needs concentration: a Spell cast once runs its course. Rolled damage is the attack's net successes + the casting attribute's mod (`damage_mod`) + Tier + Competency ("damage bonus" below is Tier + Competency).

| Tier | Shape | Range | `damage_mod` | After the cast |
|---|---|---|---|---|
| 0 | Ranged spell attack against one creature | Close | quarter | — |
| 1 | Ranged spell attack against one creature | Close | half | — |
| 2 | Burst on one creature and the squares around it | Medium | half | — |
| 3 | 20-foot radius | Long | half | For rank turns, each creature that starts its turn in the area takes Quarter Mod + damage bonus, with no roll and no save |
| 4 | 40-foot radius | Long | half | For rank turns, at the start of each of your turns roll again against every creature in the area (+ Half Mod + damage bonus); only the first roll allows a save |
| 5 | Every enemy in range | Long | half | Attack each enemy in range again every round for rank turns |

**Saves against the ladder.**

- **Tiers 0 and 1 (single target):** the target defends as against any other ranged attack — its Dodge, or a Block with a shield. Its successes are subtracted from the caster's: a defense reduces the damage, where a save for half can only halve it.
- **Tier 2 (burst):** the targeted creature defends but takes **at least half damage** whatever it rolls. Every other creature within {{Burst Radius Feet}} feet of the target, diagonals included, makes a Dexterity save for half.
- **Tiers 3–5:** every creature in the area makes a Dexterity save to halve the damage and avoid the spell's conditions. A save on the cast does not reappear on later rolls where the table says "only the first roll allows a save".

**In the catalog.** A burst is a Variant with `attack_roll: true` and an Area whose `anchor` is `target`. A Variant with an Area and no `target` is placed by its caster (Tiers 3 and 4). A Variant with `target: all` reaches every creature in range (Tier 5). Combat resolves the damage and the saves from those fields (`../encounter/encounter_design.md` → *Attack / Cast / Use Item* → *A burst*). Tier 3's *After the cast* is the Area's `linger: quarter`, which Combat applies (`../encounter/encounter_design.md` → *Lingering Areas*); the Tier 4 and Tier 5 rows of that column are applied by the DM.

*Source: the author's rulings on `claude/wizardly-allen-y2tj56`, 2026-12-02, written up on `claude/wizardly-ride-tbxz4c`.*

## Operations

### Variant resolution

A Catalog Ability's Variants are indexed by exactly one **Variant Axis** — `tier` (a list of integers) or `aspects` (a list of opaque labels). The two are mutually exclusive (validator rejects both). A Catalog Ability that declares neither has a single Variant at index 0.

Resolving a Variant at `axis_index` follows a fixed order:

1. **Apply Variant Overrides.** If `variant_overrides[axis_index]` is a dictionary, shallow-replace each key on a copy of the base Ability. **A `null` override value removes the key entirely** — this is how a higher tier opts out of a Channel Block, or how one aspect of a multi-element Spell drops a save the other aspects retain. List- and dictionary-valued overrides replace the base value wholesale; there is no deep merge.
2. **Resolve the Effect Hash** for `axis_index` against the merged Ability.
3. **Construct the Variant name.** If `name[axis_index]` is a non-empty string, that's the name verbatim and `prefix`/`suffix` at this index are ignored. Otherwise the name is `<prefix> <Ability name> <suffix>` with empty/null parts dropped.
4. **Substitute description tokens.** `{name}` tokens replaced from the resolved Effect Hash. When axis is `aspects`, `{aspect}` is replaced with `aspects[axis_index]`. Substitution applies to `description`, the Channel Block's `description` (and the Discharge `description` in reservoir mode), and any future display-string field.

Variant Overrides may not change `tier`, `aspects`, `prefix`, `suffix`, `name`, or `variant_overrides` itself — those are structural or have their own parallel-list mechanisms.

**A cast is its own Variant.** Whoever acts on a cast — asking for its targets, rolling its Save, placing its Area, routing its Effects — resolves the Variant of the Tier the Spell is cast at, never the first Variant of its series: Fireball is placed as its own radius against a Dexterity save, where Fire Dart is aimed at one creature that defends. A Variant's own name (Fireball) and a series key with a Tier (`Fire` at Tier 3, as an Item carries it) name the same Variant. Aspects that share one name (Grease: on an object, or as an area) cannot be told apart by name; such a cast keeps the Area that any of its aspects declares.

### Effect Hash resolution

The Effect Hash is a flat dictionary, but its values cross-reference each other through Formulas. Resolution walks entries in declaration order, evaluating each against a context that already contains every previously-resolved name:

- A list-valued entry on a multi-Variant Ability uses the value at `axis_index`.
- A string-valued entry is treated as a Formula and evaluated.
- Any other value is taken verbatim.

`tier` is always present (Tier 0 → {{Tier Zero Value}}, `Tier Zero Value`). `rank` is always present. `caster_tier` — the casting Creature's Tier — is supplied by the casting pipeline at cast time; it differs from `tier` (the Ability's own Tier) and lets an Effect scale with whoever cast it rather than with the affected Creature. An Ability whose `modifiers` must resolve against the caster (e.g. Magic Weapon, whose bonus follows the *caster's* Tier even when the weapon's wielder is someone else) plumbs `caster_tier` into the Active Effect's `metadata` through an Effect Hash entry, the same way `rage` plumbs `level`. Names from the Effect Hash become available as soon as they're resolved, so a later entry's Formula may reference an earlier entry's value.

Damage-expression-only variables (`success`, `critical`, `attribute`) must **not** appear in Effect Hash Formulas, Range Formulas, or Target Formulas — those are resolved before any roll. The validator does not catch this; it surfaces as an unresolved-name error at evaluation time.

### Damage Type, Severity, and Threshold

The Abilities module enforces the rules linking damage Effects to the damage_types catalog:

- A Catalog Ability may declare a `damage_type` matching a name in the catalog.
- A damage Effect's Severity comes from the **explicit per-Effect form** (`"<formula> <severity> damage"`) when present, otherwise from the Ability's `damage_type`'s default Severity.
- A Catalog Ability whose `damage_type` is **`physical`** must additionally declare a non-negative integer `threshold`. Physical damage opts into Runtime Bucketing, so Severity is decided at damage-application time by Combat — but the Threshold input is data the Ability itself must carry.
- A `threshold` field on a non-physical Ability is a validation error.
- Every damage Effect must have a determinable Severity (explicit per-Effect or via the Ability's `damage_type`).
- A Catalog Ability with `attack_roll: true` and **no** declared damage Effects is allowed — Combat computes the default Spell damage: Quarter Mod + Tier + Competency + the hit's Degree of Success (*The Elemental Ladder* names the rungs that use the Half Mod).

Aspect-axis Abilities that vary `damage_type` per aspect declare it as a parallel list (e.g. `damage_type: [fire, acid, electricity, cold]`).

### Effect classification

Every Effect string falls into exactly one of three kinds, by string shape:

- `"0"` or `"none"` → `{ kind: 'none' }`.
- `"<expression> damage"` or `"<expression> <severity> damage"` → Damage Object.
- Otherwise → `{ kind: 'effect', name: <string> }`. The Abilities module does not check that the name exists in any catalog — that's the Conditions module's job at apply time.

### Concentration checks

A **Concentration Check** is a check made with the Spell's casting skill (the skill it was cast with) to hold or complete a casting while something works against it. Whether and when one is required belongs to the rule that asks for it; this section defines how it is built.

A Concentration Check is made as a normal check, with one of two difficulty forms:

- **Success threshold.** The check must reach a Success Threshold of the stated value. Metamagic uses this form.
- **Penalty.** A Circumstance Penalty of the stated size is added to the check. Damage uses this form.

Bonuses to Concentration Checks (the Uncanny Concentration Feat) apply to both forms. Passing keeps the casting or Concentration; failing loses it, with the consequence stated by the rule that asked.

Instances:

- **Metamagic.** Using one or more Metamagic Feats ([feats_design.md](../feats/feats_design.md)) on a Spell requires an additional action spent concentrating before it is cast. Success threshold = `number of Metamagic Feats applied + Spell Tier` (Tier 0 counts as {{Tier Zero Value}}). Failing loses the Spell and its mana cost. A Feat that removes the concentration action (Quicken Spell, Spell Perfection) says so in its own entry.
- **Damage.** Taking damage while holding a Concentration or Casting Entry. Penalty = `Spell Tier + damage dealt`. Owned by Encounter ([encounter_design.md](../encounter/encounter_design.md), *Concentration enforcement*), where it is called the Concentration Save.

### Who casts a Spell

A Creature casts a Spell at its `activation_time` only where one of these gives it the Spell:

- **A Class's spellcasting ability.** The Spells its Class gave it, once the Class's progression has granted the ability that casts them and not before ([creatures_design.md](../creatures/creatures_design.md) → *Get Granted Abilities*).
- **A spell-like ability** (below).
- **An Item** that holds the Spell ([equipment_design.md](../equipment/equipment_design.md) → *Item Forms*).

A Creature with none of these for a Spell casts it only as a Ritual (below). Knowing of a Spell lets nobody cast it, and the Spells of a Ritual book are its bearer's Rituals, never its Spells to cast.

The Skill each is cast with is Creatures' ([creatures_design.md](../creatures/creatures_design.md) → *Casting Skill*).

### Rituals

A Ritual is the circle drawn out for one cast of a Spell ([abilities_glossary.md](abilities_glossary.md)). A Creature may draw one for a Spell when all of these hold:

- The Spell is in a Ritual book it carries (or among its Memorized Rituals).
- The Spell's Tier is no higher than its own.
- It holds the Feat **Ritual Casting** bound to a Skill the Spell lists ([feats_design.md](../feats/feats_design.md) → *Skill Feats*). The Ritual is cast with that Skill. A Wizard and an Arcane Trickster hold the Feat for `arcana` from level 1.

No Ritual Casting is bound to `invocation`. A Cleric's **Sacred Rites** (level 1, an Ability, not a Feat) is the one way to an Invocation Ritual: every Spell that can be cast with Invocation, no book needed, at or below its Tier.

- **Drawing it** takes the `Ritual` config's `cast_time` for the Spell's Tier, in minutes, and its `gold` for that Tier. The shortest of them is many Rounds: a Ritual is never the work of a turn.
- **Casting from it** is then one cast of the Spell, at the Spell's own `activation_time`, Mana cost and any other cost it carries. The cast uses the Ritual up.

Nothing keeps track of a Ritual being drawn: the Game Master moves the clock and takes the gold.

### Spell-like abilities

A Spell a Creature gains through a Feat, Race or Class, rather than learning it as a Spell of its own list, is a spell-like ability. It costs mana as the Spell normally does; a granting source may change the cost (a Familiar's spell-like abilities cost twice as much). Whether it also spends Arcane Study points is the granting source's rule.

### Universal forms and skills

`Universal Spell Casting Skills` and `Universal Item Forms` are appended **implicitly** at lookup time, not stored on the Ability. Data files must not list a universal entry in `skills` or `items` (validator rejects). Spells get universal skills/forms appended; Talents do not. Item-Only Spells do **not** receive universal Item Forms — only the explicit list applies, since the universal forms (scroll, wand) wouldn't make sense for them.

### Spell components

Unless the entry says otherwise, every Spell has verbal and somatic components: a creature that cannot speak cannot cast it (see `silenced`), and one that cannot move its hands and arms freely cannot either.

### Flavored conditions

A Save outcome may be a list of Effect Names, and a Spell's description may dress them in flavor. A flavored condition is the named conditions with different narration and no other rules: a laughing fit is `stunned` and `prone`.

### Conditional saves

A Save Spec may carry a `condition` field (`on_fail` or `on_fumble`) that gates whether the save is offered. The Abilities module reports conditional saves verbatim; **dispatch is the caller's job** — the Abilities module never inspects prior save results.

`fumble` outcome dispatch is also caller-side: when the save failed and its own Roll fumbled — a DoIS of −Default Fumble Threshold or less — the `fumble` outcome (if defined) replaces the plain `fail` outcome. The casting check plays no part in whether a save fumbled.

A save made later against a lasting Spell, with no new casting check against it, is an unopposed Check: Success at the Default Success Threshold, Fumble at −Default Fumble Threshold.

### Trigger lookup

Triggers are exposed via two paths:

- **On Catalog Abilities directly.** If a Spell or Talent has a `trigger` field, `GET_TRIGGER(name)` returns it. Procedural class/race features (sneak_attack, halfling_luck, etc.) live as Talents with a `trigger` field and typically omit `activation_time` / `range` / `target`.
- **Trigger is not evaluated here.** The Abilities module returns the Trigger Spec; the consuming module evaluates `condition` and applies `effect`. This keeps the Abilities module ignorant of action semantics, the same way it's ignorant of dice rolls.

A Catalog Ability may have a Trigger, a normal cast pipeline, both (an active Ability that also acts as a rider when the Creature performs the right action), or neither.

### Always-On Modifier read-through

Flat numeric bonuses while the Creature has the Ability are handled by Modifiers via the `modifiers:` field. `GET_ABILITY_MODIFIERS(ability_name)` returns the list across every Ability flavor (Catalog Ability, Always-On Modifier Ability, Stateful Ability that also grants passive modifiers). Actual application — summing across earned Abilities, posting to bonus calculations, evaluating Formulas in `add` against the Creature's level — is the Modifiers / Creatures path.

## Responsibilities

### Owned by the Abilities domain

- Loading and validating `spells.yaml`, `talents.yaml`, `stateful_abilities.yaml`, `modifier_abilities.yaml`, `roll_tables.yaml`, and `abilities_config.yaml`.
- Loading and validating **Roll Tables** (`roll_tables.yaml`): named die-tables an Ability rolls on. A Catalog Ability points at one, or at several in the order they are rolled, through its `roll_table:` field (a Talent like Kesser's Gambit → the *Kesser Reversal Table*; a Spell like Hearsay → *Town Spirits*, then *Spirit Interests*). Each table declares a `die` and its `entries`, keyed by face: a key is a face or an inclusive range of faces such as `2-3`, and together the keys cover `1..die` exactly once. A row carries a `name`, and may carry an `effect` or a `roll` list of tables to roll next; a row may be its `name` alone (the spirit a table lands on). The validator rejects a key that is neither a face nor a range, a face outside `1..die`, a face with no row or with more than one, a row with no `name`, a `roll` that is not a list of table names, and any Ability whose `roll_table` names a table that does not exist. A table named only in a row's `roll` need not exist yet. Exposed through `Abilities.roll_table(name)`, `Abilities.roll_table_row(table, face)` (the row a face lands on), `Abilities.roll_tables_for(ability)` (every table an Ability names, in order) and `Abilities.roll_table_for(ability)` (the one table an Ability fires on as a Reaction; none for a Spell, whose caster rolls its tables). The combat-side roll + resource spend lives in the Encounter domain (`../ui/encounter_roll_table_stub.md` for a Reaction's table; `../encounter/encounter_design.md` → *Roll Tables of a Spell* for the tables a Spell's caster rolls, `roll` chains included); Abilities only stores the table.
- Schema validation: rejecting unknown Types, Schools, Casting Skills, Item Forms, Properties, Save Attributes, Save Outcome Keys, Action Aliases, Real-Time Aliases, Range names, Area Shapes, Damage Type names, Trigger Event names, Bonus Type names, Polarity values; checking Variant parallel-list lengths; rejecting overrides of structural fields; rejecting universal-entry leaks; rejecting Abilities that declare both `tier` (as a list) and `aspects`; rejecting `school`/`items`/`item_only`/`polarity` on Talents.
- Validating Severity rules: every damage Effect has a determinable Severity; `damage_type: physical` requires `threshold`; `threshold` rejected on non-physical Abilities.
- Resolving Variants: applying Overrides, constructing names, performing `{name}` and `{aspect}` substitution.
- Resolving Effect Hash with axis-indexed picks and cross-reference Formula evaluation.
- Classifying Effects (none / named / damage), parsing optional inline Severity from damage Effect strings.
- Building partial contexts and evaluating damage Formulas when `success` / `critical` / `attribute` are supplied.
- Resolving the Channel Block.
- Implicitly appending Universal Casting Skills and Universal Item Forms.
- Resolving `activation_time` to a structured action / real-time / turns result, `range` to feet, `target` to either `'self'` or a count.
- Resolving a Spell to its Equipment-facing consumption view (routed `effects` list + `polarity`), and reporting a Spell's `item_only` flag.
- Filtering and listing Catalog Abilities by Type and/or School.
- Returning Trigger Specs verbatim from `GET_TRIGGER`.
- Returning `modifiers:` lists verbatim from `GET_ABILITY_MODIFIERS`.
- Returning `{ name, description }` for Stateful Abilities.

### Explicitly *not* owned here

- **Rolling dice and resolving saves.** Dice Resolution and Combat.
- **Damage Type behavior.** Severity defaults, Mechanics, Runtime Bucketing live in damage_types (folded into Combat) and its consumers.
- **Computing implicit damage from attack rolls.** Combat.
- **Applying named effects.** Conditions.
- **Active-effect bookkeeping, channel and Reservoir tracking.** Conditions and Combat.
- **Consuming spell slots, charges, mana.** Creatures and Item modules.
- **Mapping Creatures to known Abilities.** Creatures.
- **Determining who is in an `area`.** Combat computes overlap.
- **Property mechanics.** The keyword list is validated here, but behavior of each property lives elsewhere.
- **Magic Toxicity application.** Conditions reads and applies.
- **Evaluating Trigger conditions or applying Trigger Effects.** The consuming module's job.
- **Aggregating `modifiers:` entries into Creature bonus totals.** Creatures (with type-stacking rules from Combat).
- **Bonus Type stacking semantics** (which Bonus Type stacks with itself, which doesn't). Combat owns this.
- **Stateful Ability behavior.** Conditions.

### Unassigned (no current owner)

- Validating that a passed `rank` is non-negative.
- Tracking which Properties exist purely for display vs. those with mechanical effects.
- Cross-domain validation that every name in named-Effect strings whose `mechanics` are non-empty corresponds to a Condition Mechanic the Conditions module actually understands.
- Cross-domain validation that the `condition` and `condition_name` strings inside damage_types Mechanics resolve to real concepts.
