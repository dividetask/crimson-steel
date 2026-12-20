@chapter 9 Equipment

# Equipment — Design

@player
What a character carries matters as much as what they can do. This chapter covers the things a Creature owns — coins and gems, weapons and armor, magical gear, and the potions, scrolls and wands that put a spell in anyone's hands. It shows how to read the equipment tables printed at the end of the chapter, what changes when you put an item on, and what an item costs. How weapon meets armor in a fight belongs to the **Combat** chapter; this one supplies the numbers Combat uses.

@implementation
Sole owner of inventory data — Items a Creature carries or wears, plus the Currency, Gem, Shop, Loot Table, Ground Pile, and Loot Archive state that surround inventory mutation. Other domains read or mutate items only through the public entry points listed below; the underlying YAML files are not touched directly.

Sibling domains:

- **Conditions** receives the Active Effects Equipment posts on equip/unequip. Equipment writes only into the `equipment:` Source ID Namespace and uses Conditions' *Apply Effect* / *Remove Effects by Prefix* to reconcile.
- **Combat** triggers *Collect Combat Loot* at *End Combat* and queries item details during Severity Calculation.
- **Creatures** owns Creature identity. Equipment owns the Slot rules, the one-Slot-one-Item rule at equip time among them, and stores every Inventory, a Creature's included, under its Owner ID.
- **Abilities** owns the spell catalog. Equipment looks up spells stored in or inscribed into items at *Consume Item* time.

## What you carry

@player
Everything you own is an **Item**, and the list of them is your **Inventory**. Identical Items share one line with a **Quantity**; an Item that differs in any way — a higher Tier, a magical Property — gets its own line. An Item you carry is either **equipped** (worn or in hand, and doing its work) or packed away.

An Inventory can belong to a **Creature**, to the **Party** (one shared stash of coin and unclaimed gear), to a **Ground Pile** (loot lying at a place), or to a **Shop**.

## Money

@player
Prices are in Gold. The `Currency` table gives the value in Gold of each coin — Gold, Silver and Copper — and coins change freely into one another at those values. A **Gem** carries its own value. Your **Total Wealth** is the Gold value of all your coins and gems.

{{table: Currency | columns: symbol=Written, value_in_gold=Value in Gold | label: Coin}}

When you pay:

1. A price above your Total Wealth cannot be paid, and nothing is spent.
2. Coins go first, least valuable first.
3. If the coins run out, gems go next, cheapest first, each spent whole.
4. Whatever a gem overpays comes back as change in Gold.

A player character's own wealth is spent first, and the Party's purse covers the rest.

Any line of your Inventory can carry a **Restock Target** — the Quantity you like to keep. When you can resupply, **restocking** buys every such line back up to its target in one purchase, all or nothing: if you cannot pay the whole **Restock Cost**, nothing is bought.

## Wearing and wielding

@player
Worn Items occupy a **Slot**: {{Slots}}. Each Slot holds one Item, except the finger Slot, which holds {{Slot Capacity > finger}}. Armor fills the body Slot, weapons and shields are held rather than worn, and an Item that names no Slot — rations, a bedroll — is only carried. Ammunition, consumables, coins and gems are never equipped.

What you hold has limits of its own. A Two Handed weapon is equipped alone, with no other weapon beside it. Without one you may have {{Max Held Weapons}} weapons equipped at most. You carry one shield. Natural weapons are part of you and are not counted. To equip an Item where one is already in the way, take the other off first.

An equipped Item works for as long as it stays equipped: its Bonuses apply, the Abilities it grants are yours, and the spell in a Wand is yours to cast. The stacking rule from **Dice Resolution** applies — of two Bonuses of the same Type, only the larger counts. The exception is a magical Item that has gone **dormant** — sworn to another bearer, or Mana-Bound and not fed that day. Equipped or not, it works only as the mundane Item it would be without its magic (see *Loot Economy*, later in this chapter).

A **Tattoo** is permanent body art that grants Abilities. Tattoos have places of their own — {{Tattoo Slots}} — so a chest Tattoo competes only with another chest Tattoo, never with your armor. A Tattoo is always in effect and cannot be taken off. Only a **Charge Tattoo** ever goes: it fades when its last charge is spent (see *Tattoos and unique items*).

## Weapons

@player
Read an entry in the `Weapons` table like this:

- Its **category** — Ranged, One Handed or Two Handed — sets two figures from `Weapon Categories`: **base damage**, a formula built on your Strength, and **Speed**, the flat number of Combat Pool dice an attack costs on top of the dice you roll.
- Its **tags** (light, heavy, thrown and so on, from `Weapon Tags`) may carry a base damage formula or Speed of their own, which replaces the category's. If several do, the first tag listed wins.
- Its **Damage Type** — Slashing, Bludgeoning or Piercing, all of them physical — gives it a **Bleed** and a **Threshold** from `Damage Type Defaults`. With two Damage Types it takes the higher Bleed and the lower Threshold.
- A figure on the weapon's own entry overrides all of these.
- A weapon that names an ammunition type fires that `Ammunition`, sold by the bundle.
- Its **proficiency** — simple or martial — is the name a Class uses for the weapons it trains (see *Armor and weapon proficiency*).

{{table: Weapon Categories | columns: base_damage=Base damage, speed=Speed | label: Category}}

{{table: Weapon Tags | columns: damage_formula=Base damage, speed=Speed, description=What it is | label: Tag}}

{{table: Damage Type Defaults | columns: bleed=Bleed, threshold=Threshold | label: Damage Type}}

The weapons. A dash under one of the last three columns means the weapon takes that figure from its category, tags and Damage Type:

{{table: Weapons | columns: category=Category, proficiency=Proficiency, damage_type=Damage Type, tags=Tags, ammo_type=Fires, affliction=Injects, base_price=Price in Gold, base_damage=Own base damage, speed=Own Speed, threshold=Own Threshold | label: Weapon}}

{{table: Ammunition | columns: bundle_size=In a bundle, base_price=Bundle price in Gold, used_by=Fired by | label: Ammunition}}

**Threshold** decides how deep a wound goes: a hit fills the target's Minor damage up to the Threshold plus the target's Damage Resilience, then Moderate by the same amount, and the rest is Major — so a lower Threshold wounds worse. **Bleed** decides how freely it bleeds: a hit inflicts the bleeding Affliction (see **Conditions**) with a Potency of the weapon's Bleed plus the damage dealt.

**Natural weapons** — bites, claws, slams — share the table. A Creature has them because of what it is; they are never carried, bought or sold. Some inject a poison: a hit also inflicts the Affliction named on the entry, with a Potency of the listed amount plus the damage dealt. Every Creature can also attack **Unarmed**.

An attack is a Martial Roll (see **Skills** for your Dice Cap). You pay the weapon's Speed plus one Combat Pool die per die rolled, and a hit deals the weapon's base damage, plus your Martial Competency Modifier, plus the attack's Degree of Success, before armor has its say. A melee weapon in hand also lets you **Parry** at the same price.

A weapon of the Ranged category attacks with something in hand: its ammunition, or, if it has the thrown tag, the weapon itself. Taking that piece in hand is a **Draw**, and costs the Draw Cost — {{Draw Cost}} — in Combat Pool dice. An attack made without the piece in hand draws it on the way, so the Draw Cost is added to the weapon's Speed; a piece drawn in advance, as a Free Action on your own turn, costs the same then and nothing more when you attack. A thrown weapon begins the fight in hand. Melee and natural weapons draw nothing. **Combat** has the whole exchange.

## Armor and shields

@player
The `Armor` table gives every piece a **category** — Clothing, Light, Medium, Heavy or Shield, with figures in `Armor Category Defaults` — and a **material**, with figures in `Materials`. Armor protects in two ways that are worth keeping apart:

- **Damage Reduction** is subtracted from each hit before the wound is sorted into Minor, Moderate and Major. It comes from the category and does not change with the armor's Tier.
- **Damage Resilience** is added to the attacker's Threshold, so more of a blow stays Minor. Yours is your own Tier (Tier 0 adds nothing), plus your armor's Tier multiplied by its category's **Resilience Increment**, plus any Bonuses to it. Mundane armor, being Tier 0, adds none.

A **shield** gives neither. It lets you **Block**, a Defensive Action that answers melee, ranged and spell attacks alike (see **Combat**): no shield in hand, no Block.

{{table: Armor Category Defaults | columns: damage_reduction=Damage Reduction, resilience_increment=Resilience Increment, thickness=Thickness | label: Category}}

{{table: Armor | columns: category=Category, material=Material, metal=Metal Armor, base_price=Price in Gold | label: Armor}}

A material gives the object a **Hardness** and **Hit Points** (the formula uses the category's Thickness); each Tier of a magical piece adds {{Hardness Per Tier}} to its Hardness. This book does not yet give rules for breaking gear. Armor marked as metal is **Metal Armor**, which matters to some Damage Types — Electricity above all (see **Combat**).

{{table: Materials | columns: hardness=Hardness, hit_points=Hit Points | label: Material}}

## Armor and weapon proficiency

@player
Your Classes list the Armor and the weapons you are **proficient** with (see **Characters**). The lists of all your Classes count together.

- **Armor** is listed by category — Light, Medium, Heavy or Shield — and sometimes only that category's Armor that is not Metal Armor. Clothing needs no proficiency.
- **Weapons** are listed by their proficiency — simple or martial, in the `Weapons` table — or one weapon by name. A natural weapon needs no proficiency.
- **Your Race** can add weapons too: every Elf is proficient with the Longbow and the Rapier.
- A Creature with no Class, or whose Class lists nothing — a monster's Class, say — is proficient with everything.
- **Feats** add to the lists: an armor Feat gives the next of Light, Medium and Heavy after the last category your Classes give you in full, and a weapon Feat gives one weapon or one **Weapon Group**:

{{table: Weapon Groups | columns: weapons=Weapons | label: Weapon Group}}

Without proficiency you can still use the gear, at a price:

- **Armor** you are not proficient with puts a penalty on every Check and every Saving Throw you make — the Dodge included — for as long as you wear it: {{Non-Proficient Armor Penalty > Light}} for Light armor, {{Non-Proficient Armor Penalty > Medium}} for Medium, {{Non-Proficient Armor Penalty > Heavy}} for Heavy.
- **A weapon** you are not proficient with puts the Non-Proficient Weapon Penalty, {{Non-Proficient Weapon Penalty}}, as a Competency (Training) penalty on the checks you make with it: its attacks and parries.
- **A shield** is treated as a weapon: one you are not proficient with puts the Non-Proficient Weapon Penalty on the Blocks you make with it, and nothing else. An attack's Competency Modifier is added to its damage, so the damage falls too.

The Armor penalty is a Circumstance penalty: the armor is in your way, whatever your skill. The weapon penalty is a Competency (Training) penalty, like the penalty for an untrained Skill (see **Skills**), and does not add to it: only the worst Training penalty on a Roll counts. A Circumstance and a Training penalty are different types, so they stack.

## Magical gear

@player
Every Item has a **Tier**, the same measure of magical density the **Magical Tier** chapter applies to Creatures. Ordinary gear is Tier 0. On magical gear the Tier does four things:

- **On a weapon:** a Guidance Bonus equal to the Tier on attack Rolls made with it, the same amount added to its damage as bonus damage, and as many **extra dice** rolled with each attack, at the attack's Target Number. The extra dice are free: they cost no Combat Pool, they are not limited by your Dice Cap, and they never take the attack's Starting Value. Their Successes count toward the attack.
- **On armor:** more Damage Resilience and Hardness, as above.
- It unlocks **Properties** — each has a minimum Tier the Item must meet.
- It raises the price (see *What things cost*).

A weapon or a piece of armor carries one Property, and may carry Secondary Properties beside it. Those, and the other catches of magical gear — Items sworn to one bearer, Items that must be fed Mana every day, marked goods no honest merchant buys, weapons with a will of their own — are under *Loot Economy*, later in this chapter.

### Weapon Properties

@player
`Weapon Properties` gives each Property's cost, minimum Tier, and what it can go on — melee weapons, ranged weapons, ammunition. A weapon's Property is its **enchantment**. A weapon holds one at most: a second is refused while the first is on it. A few enchantments are the exception and may sit beside it as a secondary enchantment (*Secondary Properties*); a weapon never holds a third.

An enchantment adds no dice of its own. It **flavors** the extra dice the weapon's Tier already gives, and gives the weapon's magic a Damage Type:

- All the attack's bonus damage — your Competency Modifier and the amount the Tier adds — becomes damage of the enchantment's Damage Type.
- The extra dice still count their Successes toward the attack, but those Successes add no physical damage. Instead, when the attack hits, each extra die that rolled a Success deals 1 damage of the enchantment's type. An Ace deals what an Ace is worth: twice that, unless its Damage Type gives Aces another value (see **Combat**).
- That typed damage is a wound of its own, sorted by Severity under its own Damage Type, apart from the weapon's physical damage.

On a weapon with no enchantment the extra dice are plain: their Successes add physical damage like any other Success of the attack. An enchanted weapon of Tier 0 — a natural weapon that carries one, or a mundane weapon a Charge Tattoo has set alight — rolls no extra dice; the enchantment only converts its bonus damage.

| Property | The Item is called | What it does |
|---|---|---|
| Elemental | Flaming, Corrosive, Shocking or Freezing | Fire, Acid, Electricity or Cold damage — one element per Item. |
| Emotional | Wrathful | Emotional damage. |
| Radiant | Radiant | Radiant damage. |
| Subdual | Merciful | No damage: each point the enchantment would deal inflicts {{Weapon Properties > Subdual > flavor > amount}} Shock instead. The weapon's Threshold is {{Weapon Properties > Subdual > weapon_modifiers > threshold_delta}} higher. |
| Glory | Glorious | Damage of the weapon's own type. The extra dice are rolled only against a target of a higher Tier than yours, and the damage they deal is multiplied by {{Weapon Properties > Glory > flavor > multiplier}}. |
| Vicious | Vicious | Demonic damage, all of it Major. Every 1 rolled on any die of the attack deals {{Weapon Properties > Vicious > flavor > self_damage_per_one > amount}} Minor damage to the wielder. |

{{table: Weapon Properties | columns: min_tier=Minimum Tier, cost=Cost in Gold, applies_to=Goes on, subtypes=Kinds | label: Property}}

### Armor Properties

@player
`Armor Properties` reads the same way.

| Property | The Item is called | What it does |
|---|---|---|
| Fortification | Fortified | A Guidance Bonus to your Damage Resilience. Body armor only, never a shield. |
| Elemental Resistance | Fireproof, Acidproof, Grounded or Coldproof | Takes a fixed amount off every hit of its one element before the wound is sorted by Severity. |

{{table: Armor Properties | columns: min_tier=Minimum Tier, cost=Cost in Gold, applies_to=Goes on, subtypes=Kinds, damage_resistance.amount=Taken off a hit | label: Property}}

### Attribute and save items

@player
The `Items` table lists worn Items that grant a flat **Guidance Bonus** while equipped: belts for Strength, Dexterity and Constitution, headbands for Intelligence, Wisdom and Charisma, and the Cloak of Resistance for saving throws. A Bonus to an Attribute raises the Attribute itself and everything worked out from it. Each entry pairs every Bonus on offer with the Tier of the Item that grants it.

{{table: Items | columns: slot=Slot, guidance_attribute=Raises, guidance_bonus=Bonuses on offer, tier=Tier of each | label: Item}}

### Reading an item's name

@player
A magical Item's name is its Tier prefix, written `{{Tier Prefix Format}}`, then the word for its Property and for any Secondary Property, then the Item — a Tier 1 long sword with the fire Elemental Property is its Tier prefix followed by *Flaming Long sword*. A Mana-Bound Item's name starts with *{{Mana Upkeep Display Word}}*, ahead of the Tier prefix. Items of these categories show no prefix: {{Tier Hidden For}}. An attribute or save Item shows its Bonus in place of its Tier.

## Spell items and consumables

@player
A spell can be put into an object, and anyone can use it — the Item supplies the spell. The **Item Forms** a spell may take:

| Form | How you use it | Which spells | Mana | Magic toxicity | Used up? |
|---|---|---|---|---|---|
| **Scroll** | Read it to cast the spell once, as if you had cast it yourself. | Any | None | The spell's own, on its targets | Yes |
| **Wand** | While it is equipped, its spell is one you can cast. | Any | Your own, at the spell's usual cost | The spell's own, on its targets | No |
| **Potion** | Drink it; the spell takes effect on you. | Those that allow a Potion | None | The Potion's and the spell's, on the drinker | Yes |
| **Oil** | Throw it at a target at range, or apply it to one beside you. | Those that allow an Oil | None | The Oil's and the spell's, on the target | Yes |

Some spells also come as an **Orb**: {{Item Forms > orb}} This chapter gives the Orb no toxicity or price of its own yet.

The Spell list says which Forms each spell comes in; **Magic and Abilities** covers casting.

**Which Skill.** Nobody picks. An Item's spell is cast with whichever of the spell's Skills — the ones the spell names, or the universal one, {{Universal Spell Casting Skills}} — its user is best at: the highest Competency Modifier, an untrained Skill counting its Non-Proficiency Penalty; then the highest Prowess; and of equals, the one the spell lists first, the universal Skill last. Dice Cap is not weighed, so the Skill with the better Modifier is used even where it rolls fewer dice. That Skill decides the casting Check and the rank the spell is cast with. A spell you also have from one of your Classes is cast as that Class casts it.

**Rank.** The spell is cast with its user's ranks in that Skill, as any spell is. A Potion's spell is never cast with fewer than the **Potion Minimum Rank**: `{{Potion Minimum Rank}}`, worked from the Potion's Tier, Tier 0 counting as 0.5 and the result rounded down. Whoever drinks it, the spell lasts and reaches at least that far. The minimum covers what the spell reads rank for — how long it lasts or is held, how many creatures and how much ground it reaches — and nothing else: the casting Check keeps the drinker's own Dice Cap and Competency Modifier. A Scroll has no minimum.

**In a fight.** Drinking a Potion is always a Main Action. Reading a Scroll is never less than one, and takes its spell's casting time when that is longer (see **Combat**).

A Scroll or a Wand is a cast like any other, so its spell's magic toxicity, if the spell has any, lands on its targets as usual (see **Magic and Abilities**). A Potion or an Oil adds **magic toxicity** of its own, read from `Consumable Saturation` by the Item's Tier:

1. Take the **Base** and the **Minimum** for that Tier. From Tier 0 upward the Base is {{Consumable Saturation > Base}} and the Minimum is {{Consumable Saturation > Minimum}}.
2. If the Creature affected is of a lower Tier than the Item, multiply both by the **Lower Tier Multiplier**, {{Consumable Saturation > Lower Tier Multiplier}}.
3. Add the spell's own toxicity to the Base and the spell's own minimum to the Minimum, if its entry gives them. A healing Potion so imposes the Potion's toxicity and the healing spell's, added together.
4. The toxicity is the Base, less any reduction one of the affected Creature's own Abilities gives, but never less than the Minimum. A reduction that belongs to a caster does not apply to a Potion.

**Conditions** says what magic toxicity does. One consequence belongs here: once your magic toxicity is at or above your Toxicity Threshold, a helpful dose is blocked. It is used up, and neither healing nor Mana comes of it — though a Ward's Temporary Hit Points still take hold. A harmful dose is never blocked.

Also on the shelf: **alchemical items** (Alchemist's fire and Acid jars, in the `Consumables` table), which need no magical knowledge to use; **Poison Vials**, each holding doses of one poison Affliction from **Conditions**, its Quantity being the doses left; and **Ritual books**, which hold the rituals inscribed in them (see **Magic and Abilities**).

{{table: Consumables | columns: base_price=Price in Gold | label: Alchemical item}}

## Tattoos and unique items

@player
The `Tattoos` table lists each Tattoo by its place and what it grants; a Tattoo can fix the level at which a granted Ability works, so that it never grows with its bearer.

{{table: Tattoos | columns: slot=Place, grants=Grants, guidance_attribute=Raises, charges=Charges, base_price=Price in Gold | label: Tattoo}}

A **Charge Tattoo** — one with a figure under Charges — holds a few charges of
magic instead of a permanent power. Activating one is a **Free Action**, so it costs you nothing in the action
economy. Its effect — setting your weapon alight, hardening your skin, casting a
spell — lasts {{Charge Tattoo Duration}} turns. When the last charge is spent the
ink fades and the skin is bare again, ready for a new tattoo. Like every tattoo,
it can't be stolen off your body.

`Unique Items` are one of a kind: they have no price and are never for sale — the DM places them — and each grants an Ability, a spell or an effect of its own while worn.

{{table: Unique Items | columns: description=What it does | label: Unique Item}}

## What things cost

@player
An Item's **Unit Price** — the price of one — depends on what it is:

| Item | Unit Price |
|---|---|
| Weapon, armor or other gear | Base Price + Tier Surcharge + the cost of its Property and of each Secondary Property |
| Attribute or save Item | Tier Surcharge + Bonus Surcharge (there is no Base Price) |
| Ammunition, each | Base Price ÷ bundle size, plus (Tier Surcharge + Property costs) ÷ {{Magical Ammunition Divisor}} |
| Any other consumable | Base Price + (Tier Surcharge + Property costs) ÷ {{Consumable Surcharge Divisor}} |
| Essence Shard | The entry for its Tier in `Essence Shard Value` |
| Charge Tattoo | Its Base Price |
| Coin or gem | Its value in Gold |

- **Tier Surcharge:** the entry for the Item's Tier in `Default Tier Surcharge`. Tier 0 has none.
- **Bonus Surcharge:** the entry for the size of the Guidance Bonus in `Default Bonus Surcharge`.
- An Item anyone can use without magical knowledge — potion, oil, scroll, alchemical item — costs {{Innately Usable Price Multiplier}} times the result.
- A **Mana-Bound** weapon or piece of armor is cheap: its Tier Surcharge and the cost of its Property, added together, are multiplied by {{Mana Upkeep Price Fraction}} and rounded down. Its Base Price and the cost of a Secondary Property are never reduced.
- A **Potion** or an **Oil** of a spell costs the consumable price above for its Tier; a **Scroll** costs {{Scroll Price Fraction}} of that (`Scroll Price Fraction`). Tier 0 has no Tier Surcharge, so a Tier 0 Potion or Oil costs the Tier 1 price × {{Tier Zero Value}} (Tier 0 counts as {{Tier Zero Value}}) rather than nothing, and a Tier 0 Scroll {{Scroll Price Fraction}} of that.
- The Unit Price is what an Item costs to buy. What a shop pays you for one is the DM's call (see *Loot Economy* for why it is usually little).

{{table: Default Tier Surcharge | label: Tier | value: Tier Surcharge in Gold}}

{{table: Essence Shard Value | label: Tier | value: Value in Gold}}

{{table: Default Bonus Surcharge | label: Bonus | value: Bonus Surcharge in Gold}}

Ordinary gear, with the Slot it is worn in, if any:

{{table: Misc Items | columns: slot=Slot, base_price=Price in Gold | label: Item}}

### Worked example — pricing a potion

@player
A Tier 2 Potion of Heal has no Base Price and no Properties. Take the Tier 2 entry of `Default Tier Surcharge` ({{Default Tier Surcharge > 2}}), divide it by {{Consumable Surcharge Divisor}} because it is a consumable, and multiply by {{Innately Usable Price Multiplier}} because anyone can drink it.

## For the DM — shops

@player
A **Specific Shop** is a named place whose stock and gold persist; trade changes them until you **refresh** the shop:

1. For every line of stock, coins included, roll a d{{Die Size}}. On the lower half of its faces the line is gone. On the upper half it stays, but only part of it: roll percentile dice and keep that percentage of its Quantity, rounded up.
2. Roll the shop's Loot Table and add the result.

A **Generic Shop** — an alchemist, a smith — has no stock until the party walks in, and then stocks by the size of the settlement. Each entry in its list has a minimum population, below which it is not carried, and a Quantity of a base amount plus a further amount per thousand inhabitants. Its gold, for buying from the party, is a base amount plus one that grows with the square root of the population. The stock stands for the rest of the **Game Day**.

The Game Day is a count of days this chapter keeps for itself, apart from the calendar: the DM moves it on by one when a day has passed. Generic Shops and the upkeep of Mana-Bound Items go by it.

Either kind of shop buys only what its gold can cover, and no shop buys an Item that carries a Provenance Mark (see *Loot Economy*).

## For the DM — loot tables

@player
A **Loot Table** is a list of rows, read top to bottom, saying what a creature carries, a chest holds or a shop stocks. A row is one of four kinds:

| Row | What you do |
|---|---|
| **Guaranteed** | The Items are always there. |
| **Independent Chance** | Roll against the row's chance; on a success the Items are there. |
| **Weighted Choice** | Roll once and take one option from the row's list. |
| **Gated Weighted Choice** | Roll against the row's chance; on a success make a Weighted Choice. |

With real dice, read a chance as a percentage and roll percentile dice — two d{{Die Size}}s, one for tens and one for ones, a double zero counting as 100. A roll at or under the chance succeeds. For a Weighted Choice, roll once and walk down the options adding up their chances: the first whose running total reaches your roll is yours, and a roll above the total means nothing drops.

A row can remember its result under a name, and a later row can demand a particular result before it is rolled at all — that is how arrows go only to the goblin that rolled a bow. A Quantity may be a dice expression, a row marked as equipped is gear in use rather than merely carried, an option may point to another list to roll on, and a row may call for a random magical Item.

## For the DM — random magical items

@player
A row calling for a magical Item gives a recipe: the kind of gear (melee weapon, ranged weapon, ammunition, any armor, or body armor only), the Tiers allowed, and a weighted list of Properties. In order:

1. **Tier.** Choose among the allowed Tiers, by weight if the recipe gives weights, evenly if not.
2. **Item.** Choose a piece of gear of that kind the same way.
3. **Property.** Strike every Property whose minimum Tier is above the Tier rolled, or that cannot go on this kind of gear, and choose from the rest by weight. "None" is always allowed — a Tier with no Property — and is the result when nothing else survives.
4. **Kind.** If the Property comes in several kinds, as Elemental does, choose one evenly.
5. **Secondary Property.** If the recipe lists Secondary Properties, choose one from them the same way, striking those the Tier or the kind of gear rules out. "None" adds nothing.
6. **Mana-Bound.** If the recipe gives a chance of it, roll against that chance as for an Independent Chance row; on a success the Item is Mana-Bound.

The Item never has more than one Property, and one Secondary Property beside it at most. To choose by weight, turn each weight into its share of the total, as a percentage, and roll percentile dice down the list as for a Weighted Choice.

## For the DM — loot after a fight

@player
When a fight ends, everything carried by the creatures that were not on the party's side — coins included — goes into one **Ground Pile** where the fight took place, along with whatever each creature's Loot Table adds. Allies keep what is theirs. Then divide the pile: each line goes to a character, to the Party's stash, or stays put. An emptied pile is gone; one left behind lies there until you clear it.

For a record of the haul, open a **Loot Archive** entry for the pile: a list of everything found, with room beside each Item for who claimed it. A claim moves the Item from the pile to the claimant, and each Item can be claimed once. Closing the entry clears whatever is left on the pile; the record stays.

## Common types

### Item Stack

| Field | Type | Default | Description |
|---|---|---|---|
| `item_type` | string | required | Catalog name. Free-form; not validated against the catalog at write time. |
| `quantity` | number | 1 | Per the *Quantity* glossary entry. May be fractional only for Currency Item Types. Non-negative. |
| `tier` | integer | 0 | Magical infusion level. |
| `properties` | list of Property Application | `[]` | Ordered. Each entry is `{name: string, subtype: string or null, cost: number or null}` — `cost` mirrors the catalog cost at attach time so a later catalog edit does not retroactively reprice stored Stacks. |
| `inscribed_spells` | list of string | `[]` | Spell names written into the item. Empty for items without `inscribable: true`. |
| `stored_spell` | string or null | null | Single-slot spell storage. |
| `durability_damage` | integer | 0 | Stored only. |
| `name_override` | string or null | null | Replaces the Generated Display Name when set. |
| `equipped` | boolean | false | Equipped status. Identity field. |
| `value_in_gold` | number or null | null | Per-Stack Gold value. Required for Gem and Currency Stacks; null for everything else. Identity field for Gems. |
| `gem_name` | string or null | null | Optional Gem name (e.g. `"ruby"`). Identity field for Gems. |
| `guidance_bonus` | integer or null | null | Per-Stack Guidance Bonus. Required when the Item Type lists `guidance_bonus`. Identity field for guidance Items. |
| `restock_target` | integer or null | null | When non-null, the Quantity the Restock Operation brings the Stack to. |
| `sworn_to` | string or null | null | Oathbound only: the Creature ID the item is sworn to. See *Oathbound*. |
| `oath_holder` | string or null | null | Oathbound only: free-text name of who may re-swear the item (the lord or company that commissioned it). |
| `mana_upkeep` | boolean | false | The item is Mana-Bound. Identity field. See *Mana-Bound Items*. |
| `upkeep_paid_day` | integer or null | null | Mana-Bound only: the Game Day the upkeep was last paid. |
| `provenance` | string or null | null | Free-text name of the rightful owner. Non-null means the item carries a Provenance Mark. Identity field. |
| `trusted_by` | list of string | `[]` | Semi-Sentient only: Creature IDs the item trusts. Set by the DM. |
| `charges_used` | integer | 0 | Charge Tattoos only: charges spent so far. |
| `remnant_at` | timestamp or null | null | Set when a magic Weapon or Armor is destroyed: the Stack is a remnant. See *Essence Shards*. Identity field. |

### Item Type catalog entry

An Item Type lives in `equipment_config.yaml` under one of the catalog blocks (`Weapons`, `Armor`, `Items`, `Consumables`, `Books`, `Misc Items`, `Tattoos`, `Currency`, `Ammunition`). Beyond the per-category fields documented in the config file's comments, two cross-category fields are standardized:

| Field | Type | When used | Description |
|---|---|---|---|
| `spell` | string or null | Items whose magical effect derives from a known spell — chiefly Potions / Oils / Scrolls / Wands (where the spell is invoked at *Consume Item* or, for Wands, granted while equipped) and guidance Items like Cloak of Resistance (where the connection is documentary, naming the spell whose effect the item embodies). Identifies the spell by its catalog name from `abilities/spells.yaml`. For tier-array items the same `spell` covers every tier, with the spell's own tier resolution producing the variant name. |
| `grants` | list | Tattoos, Unique Items, and any Item Type conferring Abilities while borne. Each entry is either a plain Ability catalog name (from `abilities/`), or a mapping `{ ability:, class_level: }` that pins the Class Level the Ability is granted at (e.g. the Tattoo of the Viper grants `Sneak Attack` at `class_level: 1`, so its bonus never scales with the wearer). Granted while the Item is equipped; for Tattoos — always equipped — the grant is permanent. |
| `no_store` | bool | Unique Items. When true the Item Type is excluded from Store provisioning (the DM places it; it is never bought or sold). Such items typically also omit `base_price` (no gold value). |
| `description` | string | Generic catalog items. Authoritative single source of truth for the Item Type's description. Inventory Stacks must not carry a `description` override unless the Stack is a unique item whose flavor isn't captured by Type + Properties (e.g. a named magic Lute). |

### Property Application

Carried on every Property entry of a Stack:

| Field | Type | Description |
|---|---|---|
| `name` | string | The Property's catalog key. |
| `subtype` | string or null | Required iff the catalog entry has `has_subtype: true`. |
| `cost` | number | Gold cost copied from the catalog at attach time; used by Unit Price math. |

### Owner ID

A string with a kind prefix plus an identifier. Format by Owner kind:

| Kind | Form |
|---|---|
| Creature | `creature:<creature_id>` — the Creature ID owned by Creatures, never the display name. |
| Party | `party` — reserved single-instance string, no body. |
| Ground Pile | `ground:<location>` — `<location>` is a free-form string chosen by the caller. |
| Specific Shop | `shop:<shop_id>` |
| Generic Shop | `generic_shop:<shop_id>` |

Equipment never validates the body of the prefix — `creature:99999` is syntactically valid even if no such Creature exists. The prefix governs which loader services the Owner.

### Owner Record

| Field | Type | Description |
|---|---|---|
| `owner_id` | string | Per *Owner ID* above. |
| `source_file` | string | Path of the YAML file the Owner was loaded from. Mutations are written back to the same file. Runtime-created Owners default to the base file for their kind. |
| `inventory` | list of Item Stack | Append order preserved across mutations. |

Creature Owners are not stored in Equipment's own files — the `inventory` is read through the Creature accessor. The Owner Record for a Creature Owner is materialized on demand from the accessor's response; `source_file` is the Creatures-owned file path the accessor reports.

### Creature accessor

The interface a caller (typically Creatures) supplies so Equipment can read and write per-Creature Inventories:

| Method | Returns | Description |
|---|---|---|
| `get_inventory(creature_id)` | list of Item Stack | The Creature's Stacks. Empty list when the Creature has no Inventory yet. |
| `set_inventory(creature_id, stacks)` | nothing | Replaces the Creature's Inventory with the supplied list. Equipment always passes a fully reconciled list — partial updates are not part of the contract. |
| `source_file_for(creature_id)` | string | The YAML file Equipment should report as `source_file` for this Creature Owner. |

Equipment never mutates the accessor and never caches values across calls.

### Magical Item Constraint

The dict passed to *Generate Magical Item* and embedded in Inline Magical Rows:

| Field | Type | Default | Description |
|---|---|---|---|
| `category` | one of `melee`, `ranged`, `ammo`, `all_armor`, `all_body` | required | Restricts eligible Item Types and Properties. |
| `tier` | list of integer | required | Allowed Tiers. |
| `tier_weights` | map of integer → number | uniform | Optional per-Tier weight. |
| `properties_weighted` | map of name → number | required | Property→weight. The reserved name `none` yields a tiered but propertyless item. |
| `secondary_weighted` | map of name → number | `{none: 1}` | Optional. Secondary Property→weight, rolled after the primary Property. `none` yields no Secondary Property. |
| `mana_upkeep_chance` | number | 0 | Optional. Chance in `[0, 1)` that the generated item is Mana-Bound. |
| `items_weighted` | map of Item Type → number | uniform | Optional per-Item-Type weight inside the chosen Category. |

### Loot Roll Row

| Field | Type | Default | Description |
|---|---|---|---|
| `chance` | number ∈ [0, 1] | absent on Guaranteed rows | Bernoulli probability for Independent Chance and Gated Weighted Choice. |
| `item` | dict or null | null | Single payload. Mutually exclusive with `items`. |
| `items` | list of dict | null | Multi payload. |
| `options` | list of Option Entry, or named Option List | null | Weighted Choice list. |
| `equipped` | boolean | false | Row-level flag applied to every produced Stack. |
| `as` | string | absent | Roll Variable name to publish. |
| `key` | string | absent | Value to publish under `as`. |
| `when` | map of name → value | empty | AND-ed gating; row is skipped when any pair mismatches. |

## Public entry points

### Get Inventory

Input: `owner_id`.

Returns: the Owner Record's `inventory`, with positions preserved.

Looks up the Owner Record by Owner ID. For Creature Owners, delegates to the Creature accessor; for all other Owners, reads from the loaded Inventory File Set.

### Add Item

Inputs: `owner_id`, an Item Stack.

Behavior: Append the Stack to the Owner's Inventory if no existing Stack matches by Stack Identity. Otherwise *Stack Merge* into the matching Stack in place. Persist to the Owner's `source_file`.

Returns: the resulting Stack (post-merge or freshly appended).

### Remove Item

Inputs: `owner_id`, a Stack reference (either index into the Owner's Inventory or a full Stack Identity), `quantity` (number, optional; default = all).

Behavior: Decrement the matching Stack's Quantity by `quantity`. The Stack itself is not deleted — see *Cleanup*. Refuses negative `quantity` and amounts that would drop Quantity below 0 (returns an error sentinel; no persistence).

Returns: the remaining Quantity, or an error sentinel.

### Adjust Stack Quantity

Inputs: `owner_id`, Stack reference, `new_quantity` (number, ≥ 0).

Behavior: Set the matching Stack's Quantity to `new_quantity` exactly. Bypasses the per-unit decrement of *Remove Item*. Persist.

Returns: the new Quantity.

### Transfer Stack

Inputs: `from_owner_id`, `to_owner_id`, Stack reference, `quantity` (number, optional; default = full Stack).

Behavior: *Remove Item* on the source Owner, *Add Item* on the destination Owner with a Stack copy carrying the transferred Quantity and every identity field intact. Atomic: if either half fails, neither half persists.

Returns: the resulting destination Stack.

### Cleanup

Input: `owner_id`.

Behavior: Remove every zero-Quantity Stack from the Owner that does not carry a Restock Target. Persist.

Delayed cleanup lets "spend last copper, immediately gain one" stay on the same Stack across a sequence of *Remove Item* / *Add Item* calls. Callers invoke *Cleanup* when they want the Inventory tidy — typical times are end-of-turn, end-of-Combat loot transfer, and after a Restock Operation.

### Equip Stack / Unequip Stack

Inputs: `owner_id`, Stack reference.

Behavior: Flip the Stack's `equipped` flag. Because `equipped` is part of Stack Identity, this may split the Stack (equipped copy peels off as a new Stack of Quantity 1; the remainder keeps the original index). After the flip, call *Reconcile Loadout* for the Owner.

Returns: the resulting equipped (or unequipped) Stack.

### Reconcile Loadout

Input: `owner_id`.

Behavior:
1. Call Conditions' *Remove Effects by Prefix* with `equipment:<owner_id>:`.
2. For each equipped Stack in the Owner's Inventory, apply every Active Effect the Stack should post. Each Active Effect's `source_id` is `equipment:<owner_id>:<stable_stack_key>` (with a Property index suffix when the Stack posts more than one Effect — `:0`, `:1`, …).

Effects are derived from:
- The Item Type's declared Guidance Bonus, if any (Bonus Type `Guidance`, Target Key `guidance_attribute`, Amount `guidance_bonus`). For weapons, a `+N` enhancement contributes `+N Guidance` to both the attack Roll and the damage Roll — the dual application is handled by Combat at resolution time using the same Guidance entry; Equipment posts one Active Effect that Combat reads in both pipelines.
- Each Property's declared static effects (see *Property Effects* in Operations).

The mundane portion of an Item (the base armor's damage reduction, etc.) is conventionally a `Circumstance` Bonus on top of which the magical enhancement layers as `Guidance`. See the Bonus Types List in `abilities/abilities_config.yaml` for the canonical list and the per-Type descriptions.

Returns: the list of `source_id`s posted, in order.

Reconcile Loadout is idempotent. Callers invoke it after every Equip / Unequip / Add Item / Remove Item that touches equipped Stacks; the cost is one Conditions sweep plus one *Apply Effect* per equipped Stack-Effect pair.

### Get Item Details

Input: a Stack (or `owner_id` plus Stack reference).

Returns a dict with: `category`, `item_type`, `definition` (the catalog block), `tier`, `properties` (list of Property Application), `equipped`, `durability_damage`, `display_name` (the Generated Display Name or `name_override`), `unit_price` (per Unit Price formula), `slot` (when applicable), `value_in_gold` (Currency / Gem), `guidance_attribute` and `guidance_bonus` (guidance Items), `inscribed_spells`, `stored_spell`, `innately_usable`.

### Get Weapon Details

Input: a Stack with `category == Weapon`.

Returns *Get Item Details* extended with: `damage_formula` (per-weapon override → first Tag with `damage_formula` → Category default), `damage_types` (list), `bleed` (max over the Damage Types' defaults, or per-weapon override), `threshold` (min over the Damage Types' defaults, or per-weapon override, plus the sum of every equipped Property's `weapon_modifiers.threshold_delta`; `null` when explicitly null on the Weapon), `tags` (list), `ammo_type` (string or null), `affliction` (the key of a Conditions Affliction the weapon injects on a hit — e.g. a spider's `spider_venom` Bite — or `null`; Combat offers a Poison input alongside Damage / Bleed when present), `enhancement` (the weapon's +X — its Tier; 0 for a natural weapon) and `enchantment` (its one `flavor`, resolved — see *Enhancement and Enchantment*).

A Weapon's `base_damage` is its **damage field** — the amount the weapon adds to an attack; `base_damage: 0` (e.g. the Bola) means the Weapon contributes no extra damage, not that the attack deals nothing. Two further per-weapon catalog fields are **declarative** (surfaced for Combat but not yet acted on): `range_feet` (a thrown Weapon's range in feet) and `on_hit_save` (a `{ attribute, fail, success }` save the target makes when hit — the Bola's Dexterity-save-or-`prone`).

### Get Armor Details

Input: a Stack with `category == Armor`.

Returns *Get Item Details* extended with: `damage_reduction`, `material`, `base_hardness`, `effective_hardness` (`base + Hardness Per Tier × tier`), `hit_points_formula`, `thickness`, `resilience_increment`, `resilience` (`tier × increment`; 0 for Shields and Armor with null increment), `is_metal_armor` (the catalog entry's `metal` flag; default false).

### Is Item-Only?

Input: a spell name (string).

Returns: boolean. Delegates to the Abilities catalog. Exposed by Equipment so UI surfaces can suppress non-item invocation paths without a direct dependency on Abilities.

### Item Forms (Scroll / Potion / Oil / Wand)

A spell may be packaged into a consumable or held item. Which forms a spell
permits is declared on the spell itself, by the `items:` list in
`abilities/spells.yaml`:

- **Scroll** — every spell can be made into a Scroll, regardless of `items:`.
  Consuming a Scroll casts its spell once and destroys the Scroll.
- **Wand** — every spell can be made into a Wand. While a Wand is equipped it
  adds its `spell` to the wielder's castable list (the wielder casts it as if
  they knew it, channelling their own Mana); unequipping the Wand removes the
  spell. A Wand is not consumed by casting and imposes no Magic Toxicity of its own; its Spell's, if it has any, lands as for any cast.
- **Potion** — permitted only when the spell's `items:` list contains `potion`.
  Anyone may drink a Potion to cast its spell on **themselves** (the drinker is
  the target).
- **Oil** — permitted only when the spell's `items:` list contains `oil`. An Oil
  is either **thrown** to cast its spell at a target at range, or **applied** to
  an adjacent target.

`items:` therefore restricts only the Potion and Oil forms; Scroll and Wand are
universal. For example `Heal` and `Ward` carry `items: [potion, oil]` (both
forms), `Grease` carries `items: [oil]` (Oil only), and a spell with no `items:`
list can still be a Scroll or Wand but never a Potion or Oil.

**Casting skill.** When a spell is cast from an item — drinking a Potion,
throwing/applying an Oil, reading a Scroll, or casting through a Wand — the
casting check uses a skill defined on the spell (or a Universal Spell Casting
Skill, {{Universal Spell Casting Skills}}): the spell's
`skills:` list in `abilities/spells.yaml`, a family of skills (`perform_`)
standing for each of its skills the user has trained. The consumer need not be
a caster; the item supplies the spell and the spell supplies the skill.

An item's spell is always cast with the one of those skills its user is best
at, whatever the item — a Potion, a Scroll, a Wand, a Ring; nobody picks. Best
is the highest bonus — the Competency the skill's roll carries, so an untrained
skill counts its Non-Proficiency Penalty — then the highest Prowess; of equals,
the one the spell lists first, with the Universal Spell Casting Skills last. Dice Cap is not weighed: a
skill with the higher bonus is taken even where it rolls fewer dice. Whatever a
page sends in its place is dropped. The skill decides the casting check, the
spell's `rank`, and the skill its channel is rolled with afterwards. A spell
its user also has from a Class is cast as that Class casts it
([creatures_design.md](../creatures/creatures_design.md) → *Casting Skill*).

**Rank.** `rank` in a spell cast from an item is its user's ranks in that
skill, as for any cast. A **Potion**'s is never below *Potion Minimum Rank*
({{Potion Minimum Rank}}, a Formula of the Potion's Tier; Tier 0 counts as
{{Tier Zero Value}} and the result is rounded down): whoever drinks it, the spell lasts and
reaches at least that far. The minimum applies to everything the cast reads
`rank` for — durations, how long it is held, the creatures and the area it
reaches — and to nothing else: the casting check keeps the drinker's own Dice
Cap and Competency. A Scroll has no minimum.

**Autogeneration.** These forms are not enumerated in `equipment_config.yaml`.
The Catalog generates them from the Abilities Spell catalog at load: for each
Spell it synthesizes the Item Types named `Scroll of <Spell>`, `Wand of
<Spell>`, and — gated by the Spell's `items:` — `Potion of <Spell>` /
`Oil of <Spell>`, each keyed by the Spell's base name and carrying that Spell's
`spell` and `tier`. Scroll / Potion / Oil are `Consumable` and `innately_usable`
(anyone may use them); a Wand is a held `Item` (`slot: hands`) flagged
`grants_spell`. A handwritten catalog entry of the same name always wins over
the generated one. (Generated forms currently price through the standard Unit
Price formula from their Tier; a per-form price model is not yet defined.)

### Poison Vials

A Poison Vial (Category `Consumable`) holds doses of one specific poison, bound
through a `poison` field — a Conditions Affliction of category `poison` (e.g.
`spider_venom`) from `conditions/conditions_afflictions.yaml`. The number of
doses a Vial holds is its Stack `quantity`.

Like the Spell-Form Items, Poison Vials are **autogenerated**: the Catalog
synthesizes one `Vial of <Poison>` per poison-category Affliction in the
Conditions catalog (the display name title-cases the Affliction key, so
`spider_venom` → `Vial of Spider Venom`). A project may still author an explicit
entry under a `Poison Vials:` block to override a generated one. This is
**structure only**: applying a dose (coating a Weapon, or throwing / applying
the vial to a target) is not yet wired into Combat, and a Poison Vial carries no
`spell`, so *Consume Item* does not act on it.

### Consume Item

Inputs: `owner_id`, Stack reference, `target_creature_id`, `toxicity_threshold` (integer), optional `saturation_reducer` (integer, default 0).

Behavior:
1. Look up the spell carried by the Stack via Abilities (`stored_spell` for Spell Storing items, `spell` field on the catalog Item Type for Potion / Oil / Scroll, etc.).
2. Resolve the spell's Effects at the Stack's Tier.
3. For each Effect:
   - `minor_damage` / `moderate_damage` / `major_damage` — route through Combat's Severity Calculation if the Effect is an attack, otherwise call Conditions' *Apply Heal* (worst-first cascade keyed by the Severity).
   - `mana` — call the Creatures domain to restore the supplied amount of Mana.
   - `temp_hp` — call Conditions' Temporary HP grant.
   - explicit Damage Effects — route through Combat's *Apply Damage*.
4. Impose Magic Toxicity per Item-form rules (see *Item-Form Toxicity* in Operations). Scrolls and Wands skip this step.
5. Decrement Quantity by one when the Item Type's Category is `Consumable`.
6. Call *Cleanup* on the Owner.

Returns: a result struct with the resolved spell name, the per-Effect outcomes, and the Toxicity Cost imposed (0 for Scrolls and Wands).

The *Saturation Gate* applies before steps 3 and 4: when the caller-supplied `toxicity_threshold` is non-null and the target's Magic Toxicity (read through Conditions) is at or above it, Cure and Mana Effects are skipped; Ward Effects (Temporary HP) are applied regardless. Equipment does not compute the Threshold — the caller passes it in.

### Get Total Wealth

Input: `owner_id`.

Returns: number. Sum of `quantity × value_in_gold` across every Currency and Gem Stack in the Owner's Inventory.

### Debit Wealth

Inputs: `owner_id`, `amount` (number, ≥ 0).

Behavior:
1. If `amount > Total Wealth`, return an error sentinel without modifying state.
2. Sort Currency Stacks ascending by `value_in_gold`. Spend Quantity from the cheapest first until `amount` is consumed; any partial consumption decrements the Stack's Quantity. The "cheapest first" rule means Copper drains before Silver before Gold, so the densest denominations remain available longest.
3. If `amount` still positive after Currencies are exhausted, sort Gem Stacks ascending by `value_in_gold` and consume Gems whole, cheapest first. Each consumed Gem may overpay; the overpayment accumulates.
4. After Gems are exhausted, refund any accumulated overpayment as a Gold Currency Stack (added via *Add Item*).
5. Persist.

Returns: the resulting Gold change refunded (number, ≥ 0).

### Roll Loot Table

Inputs: `table_id`, optional Random Seed (for deterministic testing).

Behavior:
1. Read the Loot Table by ID.
2. Iterate the table's `rolls` list in order. For each Row:
   - Evaluate `when` against the current Roll Variables; skip if any pair mismatches.
   - Resolve the Row by its shape (Guaranteed / Independent Chance / Weighted Choice / Gated Weighted Choice).
   - If the Row publishes via `as`, store the resulting `key:` in Roll Variables. A skipped Row does not publish. A variable the caller seeded with a list matches when the list holds the expected value.
3. Collect every produced Item Stack in order.

Returns: the list of produced Item Stacks. Persistence is the caller's responsibility — *Roll Loot Table* does not place the Stacks anywhere.

### Generate Magical Item

Input: a Magical Item Constraint.

Behavior:
1. Pick a Tier from `tier` weighted by `tier_weights` (uniform default).
2. Pick an Item Type from the catalog matching `category`, weighted by `items_weighted` (uniform default).
3. Pick a Property from `properties_weighted` filtered by `min_tier ≤ picked_tier` AND `applies_to includes category`. The reserved name `none` always passes the filter and yields a propertyless item.
4. If the Property has `has_subtype: true`, pick a Subtype uniformly from the Property's `subtypes`.
5. Pick a Secondary Property from `secondary_weighted`, filtered the same way. `none` adds nothing.
6. Draw `u ∈ [0, 1)`; the item is Mana-Bound when `u < mana_upkeep_chance`.
7. Build the Stack: Quantity 1, Tier as picked, Properties = `[picked]` (or empty if `none`) followed by the Secondary Property if any, `mana_upkeep` per step 6, `equipped` per the constraint (default false).

Returns: the generated Item Stack.

### Collect Combat Loot

Inputs: a list of Combat Loot Entries — `{combatant_id, creature_id, ally}` — plus a `location` (the Ground Pile location to gather into).

Behavior:
1. For each entry with `ally: false`:
   a. Read the Combatant's Inventory via *Get Inventory* against `creature:<creature_id>`.
   b. If the Creature Reference declares a `loot_table`, *Roll Loot Table* against it and collect the resulting Stacks.
   c. Move every Stack from the Combatant's Inventory plus the rolled Stacks into a Ground Pile Owner with `owner_id = "ground:<location>"`. Stack Identity governs merging on the destination side. Currency Stacks are moved too.
   d. Empty the source Inventory of every moved Stack (via *Remove Item*).
2. Persist the Ground Pile to `loot.yaml`.
3. Entries with `ally: true` are skipped entirely — no Inventory read, no Loot Table roll.

Returns: the Ground Pile Owner ID. When no non-ally entries exist, no Ground Pile is created and the result is `null`.

The `location` is supplied by the caller — Crimson Steel's Encounter passes the active Map (`map_<map_id>`), so loot the party leaves behind when it moves to a new Map is no longer surfaced (the next Map has its own pile).

### Drop Stack

Inputs: `owner_id`, Stack reference, `location` (string), `quantity` (number, optional; default = full Stack).

Behavior: *Transfer Stack* the Quantity into the Ground Pile Owner `ground:<location>`. Creates the Ground Pile if missing.

Returns: the destination Stack.

### Distribute Loot Pile

Inputs: `pile_owner_id` (a Ground Pile), `assignments` (a list of `{stack_ref, target_owner_id}` — `target_owner_id` is `null` for "leave on pile", `"party"` for the General Sell Pile, `"creature:<id>"` for a specific PC, or `"skip"` to mark the Stack as ignored and leave it on the pile).

Behavior:
1. For each assignment, look up the Stack on the source pile by `stack_ref` (index or identity match).
2. Resolve the target:
   - `"party"` → *Transfer Stack* into the Party Owner.
   - `"creature:<id>"` → *Transfer Stack* into that Owner's Inventory.
   - `"skip"` / `null` → leave the Stack on the pile (no transfer).
3. After all transfers, if the pile is empty, call *Cleanup* to remove the Ground Pile Owner entirely.

Returns: a list of the resulting destination Stacks (one entry per non-skipped assignment, `null` for skipped ones).

The pile is also removed explicitly when the DM "deletes" it from the post-combat loot stub — *Distribute Loot Pile* called with every Stack assigned to `"skip"` will leave the pile in place; an explicit *Cleanup* call (or a single `{stack_ref: "*", target_owner_id: "delete_pile"}` sentinel — implementation choice) discards the pile and its remaining contents.

### Open Loot Archive

Inputs: `ground_id` (an existing Ground Pile Owner ID), optional `label`, optional `notes_ref`.

Behavior: Create an Archive Entry. Snapshot the Ground Pile's Inventory; each item record carries the original Stack and `claimed_by: null`. The Ground Pile remains in place; the Archive Entry coexists.

Returns: the Archive Entry ID.

### Claim From Loot Archive

Inputs: `archive_id`, item record reference (index or matching identity), `claimer_owner_id`.

Behavior: Atomically — set the item record's `claimed_by` to `claimer_owner_id` AND *Transfer Stack* the matching Stack from the Ground Pile into the claimer's Inventory. Refuses claims when `claimed_by` is already non-null.

Returns: the resulting destination Stack.

### Close Loot Archive

Input: `archive_id`.

Behavior: Mark the Archive Entry `closed: true` and remove the corresponding Ground Pile from `loot.yaml`. Archive Entry persists.

Returns: nothing.

### Restock

Inputs: `owner_id`.

Behavior: Compute the Restock Cost across understocked Stacks. If `Total Wealth < Restock Cost`, return an error sentinel without modifying state. Otherwise, *Debit Wealth* the Restock Cost and increment every understocked Stack's Quantity to its Restock Target. Atomic.

Returns: the Restock Cost paid, or an error sentinel.

### Refresh Specific Shop

Input: `shop_id`.

Behavior:
1. For each Stack in the Shop's Inventory, Currency Stacks included: roll a d`Die Size` (d{{Die Size}}). On a result `≤ floor(Die Size / 2)`, remove the Stack entirely. Otherwise roll percentile dice (a uniform integer `p` in `[1, 100]`) and set its Quantity to `ceil(current Quantity × p / 100)`, which is never below 1.
2. *Roll Loot Table* against the Shop's `shop_template`.
3. *Add Item* each rolled Stack into the Shop (Stack Identity governs merging).
4. *Cleanup* the Shop.

Returns: the resulting Inventory.

### Visit Generic Shop

Inputs: `shop_id`, `population`.

Behavior:
1. Look up the Active Generic Shop for `shop_id` and the current Game Day. If one exists, return it (the first visit's `population` stands for the rest of the day).
2. Otherwise, materialize fresh stock from the Generic Shop's population-scaled stocking rules (see *Generic Shop stocking*) and persist it as an Active Generic Shop with `generated_at_day = current_day`.

Returns: the Active Generic Shop Owner ID.

### Generic Shop stocking

A Generic Shop in `shops.yaml` is **not** backed by a Loot Table. It declares a `name`, a purchasing-budget formula (`base_gold`, `gold_per_sqrt_pop`), and a `stock` list. Each stock entry carries `item`, `min_pop`, `qty_base`, `qty_per_kpop`, and an optional `tier` (selecting the variant for tier-array Item Types). Given a `population`:

- **Budget** — the Shop's purchasing Gold, materialized as a Gold Stack in its Inventory:
  `base_gold + floor(gold_per_sqrt_pop * sqrt(population))`.
- **Per-item Quantity** — an entry is stocked only when `population >= min_pop`; its Quantity is
  `qty_base + floor(qty_per_kpop * population / 1000)`.

Population is the load-bearing variable: larger settlements stock deeper and carry more buying Gold. The result is a fully materialized Inventory (Gold Stack first, then one Stack per stockable entry).

### Advance Time

Input: none.

Behavior: Increment `state.current_day` in `shops.yaml`. Expire every Active Generic Shop with `generated_at_day < state.current_day`. Persist.

Returns: the new Game Day.

### Add Loot Table / Remove Loot Table

Inputs: Loot Table definition (Add); Loot Table ID (Remove).

Behavior: Add appends a Loot Table to the base `loot_tables.yaml` and validates that the ID is unique across every loaded `loot_tables*.yaml`. Remove deletes the named Loot Table from the file it was loaded from. Both persist immediately.

Returns: nothing.

## Operations

### Stack Identity matching

Two Stacks match for *Stack Merge* iff **every** identity field is equal under the listed comparison:

- `item_type`, `tier`, `stored_spell`, `durability_damage`, `name_override`, `equipped`: equality.
- `properties`: list equality, order-sensitive. Two Property Applications match when `name`, `subtype`, and `cost` are all equal.
- `inscribed_spells`: list equality, order-sensitive.
- `value_in_gold`, `gem_name`: equality, only when `item_type` is `Gem`. Ignored on non-Gem Stacks (always equal across non-Gem Stacks).
- `guidance_bonus`: equality, only when the Item Type lists `guidance_bonus`. Ignored otherwise.
- `restock_target`: NOT part of identity. A `restock_target` conflict is resolved by keeping the earlier Stack's value and logging a warning.

### Unit Price formula by Category

| Category | Formula |
|---|---|
| Weapon, Armor | `Base Price + Magic Portion + sum(Secondary Property.cost)`, where `Magic Portion = Tier Surcharge[tier] + primary Property.cost`. When `mana_upkeep` is true, `Magic Portion = floor(Magic Portion × Mana Upkeep Price Fraction)`. |
| Essence Shard | `Essence Shard Value[tier]` |
| Charge Tattoo | `Base Price` |
| Guidance Item | `Default Tier Surcharge[tier] + Default Bonus Surcharge[guidance_bonus]` (no Base Price; per-Item `tier_surcharge` not used for guidance Items) |
| Ammunition | `(Base Price / bundle_size) + (Tier Surcharge[tier] + sum(Property.cost)) / Magical Ammunition Divisor` |
| Non-ammo Consumable | `Base Price + (Tier Surcharge[tier] + sum(Property.cost)) / Consumable Surcharge Divisor` |
| Currency | `value_in_gold` |
| Gem | `value_in_gold` |

Tier 0 contributes 0 surcharge. Tier Surcharge is the Per-Item map when the Item Type declares one; otherwise the Default. When `innately_usable: true`, the final formula result is multiplied by *Innately Usable Price Multiplier*.

### Property Effects

A Property catalog entry may declare any combination of three effect-shape fields. Combat consumes them at the relevant moment (equip time, attack time, damage time).

**`effects:`** — Static on-equip Active Effects. Each entry uses the same fields Conditions consumes (`target_key`, `bonus_type`, `amount`, optional `ends_on_round`, optional `metadata`). At *Reconcile Loadout* time, every equipped Stack's Property effects are posted to Conditions with `source_id = equipment:<owner_id>:<stable_stack_key>:<effect_index>`. Subtyped Properties may declare per-Subtype Effects; the Subtype on the Stack picks which list is posted. Each `bonus_type` value must name an entry in the canonical Bonus Types List in `abilities/abilities_config.yaml`. Equipment does not validate the name itself — Modifiers / Conditions reject unknown names downstream.

**`flavor:`** — The weapon's enchantment. See *Enhancement and Enchantment* below.

**`weapon_modifiers:`** — Per-weapon stat adjustments the Property applies. Schema:

| Field | Type | Default | Description |
|---|---|---|---|
| `threshold_delta` | integer | 0 | Added to the weapon's Threshold (for damage-bucketing rules in Combat). |

**`damage_resistance:`** — Incoming-damage filter the Property applies when the wearer is hit by damage of a matching type. Schema:

| Field | Type | Default | Description |
|---|---|---|---|
| `damage_type` | string | required | Literal Damage Type name (`fire`, `radiant`, etc.) or the sentinel `from_subtype` (use the Stack's Subtype). |
| `amount` | non-neg integer | required | Damage of the matching type to eliminate from each incoming attack, before Severity bucketing. |

Combat consults `damage_resistance` during the Severity Calculation pipeline: for each equipped Property whose `damage_type` matches the incoming attack's type, subtract `amount` from the raw damage (clamped at zero) before bucketing.

### Enhancement and Enchantment

A weapon's **+X** is its Tier. A weapon holds **at most one enchantment** — one Property that declares a `flavor:`; a second is refused (*Property limit*), a Secondary Property aside.

- **+X (any weapon).** +X Guidance on the attack Roll (it lowers the TN) and +X bonus damage. The attack also rolls **X extra dice**, at the attack's TN. They are free: no Combat Pool, not limited by the Dice Cap, and they never get the attack's Starting Value. Their Successes count toward the attack.
- **Untyped weapon.** The extra dice are plain: their Successes add physical damage like any other.
- **Typed weapon (an enchantment).** The extra dice are **flavored**. All the bonus damage (Competency + the +X) converts to the flavor's Damage Type. A flavored die's Successes count toward the attack but add **no** physical damage; instead, when the attack hits, each flavored die that rolled a Success deals 1 damage of the flavor's type (an Ace deals the type's critical value, 2 by default). A +0 typed weapon rolls no extra dice; it only converts the bonus damage. Damage Reduction, Inherent damage reduction and a Reaction's reduction come off the physical damage first; what is left of them comes off the flavored damage, floored at 0.

The typed damage is its **own** Severity Calculation, separate from the weapon's physical damage.

**`flavor:`** schema:

| Field | Type | Default | Description |
|---|---|---|---|
| `damage_type` | string | — | A Damage Type, or the sentinel `from_subtype` (the Stack's Subtype) or `from_weapon` (the weapon's own type). |
| `effect` / `amount` | string / int | — | Instead of damage: a Conditions effect applied per point of typed damage. Merciful: `shock`, {{Weapon Properties > Subdual > flavor > amount}} — {{Weapon Properties > Subdual > flavor > amount}} Shock per point. |
| `severity` | string | derived | Forces the typed damage into one Severity bucket. Vicious: `major`. |
| `multiplier` | int | 1 | Multiplies the flavored dice's damage. Glorious: {{Weapon Properties > Glory > flavor > multiplier}}. |
| `only_vs_higher_tier` | bool | false | The extra dice are rolled only against a higher-Tier target. Glorious. |
| `self_damage_per_one` | dict | — | `{ severity, amount }` dealt to the wielder for every 1 rolled on any die of the attack. Vicious: {{Weapon Properties > Vicious > flavor > self_damage_per_one > amount}} {{Weapon Properties > Vicious > flavor > self_damage_per_one > severity}}. |

| Enchantment | Type | Notes |
|---|---|---|
| Flaming / Corrosive / Shocking / Freezing | fire / acid / electricity / cold | `from_subtype` |
| Wrathful | emotional | |
| Radiant | radiant | Also what Divine Favor makes a weapon. |
| Merciful (Subdual) | {{Weapon Properties > Subdual > flavor > amount}} Shock per point | Keeps its `threshold_delta`. |
| Vicious | demonic, forced Major | {{Weapon Properties > Vicious > flavor > self_damage_per_one > amount}} {{Weapon Properties > Vicious > flavor > self_damage_per_one > severity}} to the wielder per 1 rolled. |
| Glorious | the weapon's own type, ×{{Weapon Properties > Glory > flavor > multiplier}} | Extra dice only against a higher-Tier target. |

**Divine Favor** (War) and **Glorious Weapon** (Glory) put a `radiant_weapon` / `glorious_weapon` modifier of their Tier on the wielder: their weapons become +N Radiant / Glorious weapons, N = the spell's Tier or the weapon's own +X, whichever is higher, superseding the weapon's enchantment. With both, the higher Tier wins.

*Get Weapon Details* surfaces `enhancement` (the +X; 0 for a natural weapon) and `enchantment` (the resolved `flavor`, sentinels expanded, or null).

`flavor`, `weapon_modifiers`, and `damage_resistance` are not posted to Conditions as Active Effects — they are consumed by Combat at attack / damage time. Equipment's role is to surface them through *Get Item Details*; Combat reads the relevant Property entries when building the attacker's Roll or resolving incoming damage.

### Armor and Weapon Proficiency

A Creature is **proficient** with the Armor categories and the weapons its Classes list ([class_descriptions.yaml](../creatures/class_descriptions.yaml): `armor_proficiencies`, `weapon_proficiencies`; an archetype without an entry reads its parent Class's). The lists of all of its Classes count together.

- **Armor.** An entry is an Armor category (`Light`, `Medium`, `Heavy`, `Shield`), or `{category, metal: false}` for that category's non-metal Armor only. Clothing needs no proficiency.
- **Weapons.** An entry is a weapon's `proficiency` (`simple`, `martial`) or the name of one weapon. A natural weapon needs no proficiency. The Race's `weapon_proficiencies` ([creatures_race.yaml](../creatures/creatures_race.yaml), joined down its chain) count with the Classes' lists.
- **No list.** A Creature with no Class, or with a Class that has no entry (a monster's Class, an NPC Class), is proficient with everything.

Feats add to it ([feats_design.md](../feats/feats_design.md) → *Effects*): each `armor_proficiency` step adds the next of Light, Medium, Heavy after the last category the Classes give in full; a `weapon_proficiency` Feat adds the weapons of its Choice, a weapon group or one weapon.

**Without proficiency**:

- A Creature wearing Armor it is not proficient with takes `Non-Proficient Armor Penalty` for that Armor's category as a Circumstance penalty on **every check and every Saving Throw**, the Dodge included, for as long as it wears it; of several such Armors the worst counts.
- An attack or parry made with a weapon the Creature is not proficient with takes the `{{Non-Proficient Weapon Penalty}}` as a Competency (Training) penalty.
- A shield is treated as a weapon: a Block made with one the Creature is not proficient with takes the `{{Non-Proficient Weapon Penalty}}` as a Competency (Training) penalty (`EquipmentTraining.shield_penalty`). A shield puts no penalty on any other roll. The weapon's bonus damage is the attack's Competency, so it falls with it.

The weapon penalty is a Competency (Training) penalty, as Proficiencies' Non-Proficiency Penalty is: of the two only the worst counts. The Armor penalty is a Circumstance penalty and adds as well. All are summed with the roll's Prowess and Focus bonuses into the one Competency Modifier ([proficiencies_design.md](../proficiencies/proficiencies_design.md) → *Non-Proficiency Penalty*). The Armor penalty also falls on Saving Throws.

### Weapon groups

`Weapon Groups` in `equipment_config.yaml` names the groups the Feats choose from. A weapon belongs to every group that lists it in `weapons`, whose `tag` it carries, or — for a `natural: true` group — when it is a natural weapon. A weapon may be in several groups, or in none.

| Group | Weapons |
|---|---|
| Axes | Hand axe, Battleaxe, Great axe, Greataxe |
| Heavy Blades | Great sword, Falchion |
| Light Blades | Dagger, Short sword, Long sword, Rapier |
| Bows | Longbow, Short bow, Shortbow, Crossbow, Hand crossbow |
| Flails | Whip |
| Hammers | Mace, Warhammer, Club |
| Monk Weapons | Unarmed, Quarterstaff |
| Natural | every natural weapon |
| Polearms | none yet |
| Spears | Spear, Javelin |
| Thrown Weapons | Sling, and every `thrown` weapon (Hand axe, Javelin, Net, Bola) |

### Stable Stack Key

Computed at *Reconcile Loadout* time:

- Armor / Item: `<item_type>:<slot>` (slot resolved from the catalog `slot:`; defaults to `body` when absent).
- Weapon: `<item_type>:hand:<index>` where `index` disambiguates two-weapon configurations (0 for the first equipped copy, 1 for the second). Index is recomputed each Reconcile; callers should not depend on it across calls beyond the lifetime of one equipped state.
- Tattoo: `<item_type>:tattoo:<slot>` — the `tattoo:` infix keeps Tattoo keys in their own namespace, so a Tattoo and a worn Item may occupy the same body location without colliding.
- Ammunition / Consumable / Currency / Gem: never equipped. *Equip Stack* on these is an error.

### Tattoos

A Tattoo is permanent body art (catalog `category: Tattoo`) that confers the
Abilities in its `grants` list. Tattoos differ from worn Items in three ways:

- **Parallel slots.** A Tattoo occupies a Tattoo Slot (the `Tattoo Slots`
  namespace in `equipment_config.yaml`), not a worn-Item Slot. A `chest` Tattoo
  does not conflict with chest Armor — only with another `chest` Tattoo.
  Creatures enforces "one Tattoo per Tattoo Slot" independently of the worn-Item
  one-per-Slot rule.
- **Always equipped.** A Tattoo has no un-equipped state and carries no
  `equipped` field; it is treated as equipped at all times, so its `grants`
  Abilities are always active.
- **Permanent.** A Tattoo cannot be removed or unequipped. *Equip Stack* and
  *Unequip Stack* are errors on a Tattoo; it is conferred (and its Abilities
  granted) for as long as the Creature carries it. The one exception is a
  spent Charge Tattoo (below), which fades.

#### Charge Tattoos

@implementation
Catalog `subtype: Charged` with `charges` (integer ≥ 1) and
`activation_time: free`. The effect is one of:

- `effects` — Active Effects posted to Conditions for {{Charge Tattoo Duration}}
  turns, `source_id = equipment:<owner_id>:<stable_stack_key>:charge:<n>`.
- `grants_property` — `{name, subtype}` of a Weapon Property added to the
  bearer's currently held weapon for the duration. It does not count against
  that weapon's Property limit.
- `spell` — the named spell, cast at the Tattoo's Tier with no Mana cost.

Activating increments `charges_used`. When `charges_used = charges`, the Tattoo
Stack is removed after the effect is posted; the effect still runs its full
duration. Activating a Tattoo whose effect is already running on the bearer is
allowed and stacks per Conditions' normal Bonus Type rules.

### Generated Display Name

When `name_override` is null:

```
<tier_prefix> <property_prefixes...> <item_name> <property_suffixes...>
```

- `tier_prefix`: substituted from *Tier Prefix Format* with `{tier}`. Omitted for Tier 0 and for Item Types whose Category appears in *Tier Hidden For*.
- `property_prefixes` / `property_suffixes`: each Property's Display block declares a `word` and an optional `position` (`prefix` or `suffix`; default = *Default Property Position*). For subtyped Properties, the Display block is keyed by Subtype.
- Properties apply in `properties` order. Prefix Properties stack left-to-right ahead of the Item Type; Suffix Properties stack right-to-left after it.
- A Mana-Bound Stack puts *Mana Upkeep Display Word* first, ahead of the `tier_prefix`.

### Item-Form Toxicity

Imposed at step 4 of *Consume Item*. Only **Potions** and **Oils** route through this step. A Scroll or a Wand is cast, so its Spell's own toxicity lands on its targets as for any cast (Encounter → the cast's Magic Toxicity).

For Potions and Oils, given the item's Tier `T`, the target Creature's Tier `target_tier`, and the caller-supplied `saturation_reducer`:

1. Read `base = Consumable Saturation.Base[T]` and `minimum = Consumable Saturation.Minimum[T]`.
2. When `target_tier < T`, multiply both `base` and `minimum` by *Lower Tier Multiplier*.
3. Add the Spell's own toxicity: its `effect_hash.saturation` to `base` and its `effect_hash.minimum_saturation` to `minimum` (both floored; none when the Spell has none). A healing Potion so imposes the Potion's toxicity and the healing Spell's, added.
4. `saturation_cost = max(base − saturation_reducer, minimum)`.

The `saturation_reducer` argument is the drinker's own (Saturation Resistance): it lowers the cost without going under the floor. A caster's reductions (Improved Healing) do not apply to a Potion.

Equipment calls Conditions' *Apply Magic Toxicity* with the computed `saturation_cost` and `Toxicity Source Kind = positive` for cure / buff effects and `Toxicity Source Kind = forced` for damage effects. The classification follows the spell's polarity, read from the Abilities catalog.

### Loot Roll Row resolution

For each Row shape:

- **Guaranteed**: `item` or `items` always becomes a Stack.
- **Independent Chance**: draw `u ∈ [0, 1)`; if `u < chance`, the payload becomes a Stack. Otherwise nothing.
- **Weighted Choice**: draw `u ∈ [0, 1)`; walk the options in declared order accumulating `chance` values. The first option whose cumulative sum exceeds `u` wins. If `u` exceeds the cumulative total, nothing drops — this is the "remainder when `sum(chance) < 1`" behavior.
- **Gated Weighted Choice**: roll Independent Chance against `chance`. On success, do a Weighted Choice across `options`. On failure, nothing.

Roll Variables flow:

- A Row with `as: var_name` publishes its outcome's `key:`. Weighted Choice rows publish the winning option's `key`; other shapes publish the Row's own `key`. A Row that produces no Stack publishes `null`.
- A Row with `when: {var_name: expected_value}` is evaluated *before* its own roll. If any pair mismatches (including comparing an unset variable against a non-null expected value), the Row is skipped without rolling. A skipped Row does not publish.

### Magical Item generation filter

The Property filter at step 3 of *Generate Magical Item*:

- `min_tier ≤ picked_tier`.
- `applies_to includes category` (literal containment; `melee`, `ranged`, `ammo` only match Weapon Categories; `all_armor` and `all_body` only match Armor — the latter excluding Shields).
- The reserved name `none` is always eligible and bypasses both filters.

If no Property passes the filter, *Generate Magical Item* falls back to `none` (the catalog must always permit propertyless results).

### Source-file tracking

Every Owner Record carries `source_file`. Mutations rewrite the owning file in place. Runtime-created Owners default to:

- Ground Piles → `loot.yaml`.
- Specific Shops → `shops.yaml`.
- Active Generic Shops → `shops.yaml` (under `active_generic_shops`).
- Loot Archive Entries → `notes_loot.yaml`.

Creature Owners write through the Creature accessor's `source_file_for` reply.

Multi-file overlays (`loot-arc1.yaml`, `loot-arc2.yaml`, etc.) are supported by reading every matching `loot*.yaml`. Writes go back to whichever file the Owner came from.

## Loot Economy

@player
Magic gear is worth a fortune on paper, but the people who own it take steps to
keep it from being stolen and sold. Looted magic is almost always worth far more
in your hands than at a merchant's counter.

@implementation
The rules below are what make that true. Each surfaces through *Get Item
Details* as two extra fields: `dormant` (boolean — the item's magic does not
work for this bearer right now) and `dormant_reasons` (list of `oathbound`,
`upkeep_unpaid`). A dormant item works as a mundane item of its type: no Tier
bonuses, no Property effects, riders or resistances.

### Property limit

@player
A weapon or piece of armor carries **one** enchantment. A few special
enchantments — **Secondary Properties** such as Oathbound and Death Shatter —
can sit alongside it, but never more than {{Max Secondary Properties}}.

@implementation
A Weapon or Armor Stack holds at most one primary Property (any entry of
`Weapon Properties` / `Armor Properties`) plus at most
{{Max Secondary Properties}} entries of `Secondary Properties`. *Add Item* and every Property
mutation reject a Stack that breaks either limit. Secondary Property cost is
flat — never scaled by Tier — and is never reduced by Mana-Bound pricing.
Charge Tattoo `grants_property` effects are temporary and ignore the limit.

### Oathbound

@player
An **Oathbound** item is sworn to one bearer. In anyone else's hands it is
dormant — a plain sword, a plain breastplate. Lords and mercenary companies swear
their soldiers' gear so that a dead or deserting guard leaves nothing worth
stealing. Only the oath's holder (the lord or company that commissioned it) can
swear the item to someone new. Otherwise the only use a thief has for it is to
break it down into Essence Shards.

@implementation
Secondary Property `Oathbound`. The Stack records `sworn_to` (Creature ID) and
`oath_holder`. When the Stack's owner is not `creature:<sworn_to>`, the item is
dormant with reason `oathbound`. Re-swearing sets `sworn_to`; it is a DM action
in the tooling, never something a player does alone. *Unit Price* is unchanged
by dormancy — the price is what the item costs to commission.

### Death Shatter

@player
A **Vengeful** item carries a Death Shatter enchantment. If its bearer dies
while wielding or carrying it, the item bursts. Whoever landed the killing blow
takes force damage if they were within {{Death Shatter Range}} feet. The item
is destroyed. Archers and spellcasters at a distance are safe; the soldier who
cut the bearer down is not.

@implementation
Secondary Property `Death Shatter`. Trigger: the bearer becomes Dead while the
Stack is in their Inventory (equipped or not). Combat resolves it:

1. Identify the Creature that dealt the killing blow. If none, or it is farther
   than {{Death Shatter Range}} feet from the bearer, skip to step 4.
2. Roll `Death Shatter Dice[tier]` dice. Each Success is 1 Major force damage.
3. The killer makes a one-sided Dexterity save carrying the item's Tier as its
   Inherent Penalty, the way an Affliction save carries the inflicter's. On a
   success, the damage is `floor(damage / 2)`.
4. Remove the Stack. It never reaches *Collect Combat Loot*.

### Mana-Bound Items

@player
A **Mana-Bound** item is a cheap enchantment: it costs a fraction of the normal
price, but it is magical only on days its bearer feeds it Mana — a hefty
amount that grows with its Tier (*Mana Upkeep Per Tier*). Skip a day and it is a mundane
item until you pay again. Guards who never cast spells barely notice the cost;
an adventurer who needs that Mana for a fight usually can't afford it.

@implementation
Stack field `mana_upkeep: true`. Paying the upkeep spends `Mana Upkeep Per
Tier[tier]` Mana through Conditions and sets `upkeep_paid_day` to the current
Game Day. The item is dormant with reason `upkeep_unpaid` whenever
`upkeep_paid_day` is not the current Game Day. Paying a second time on the same
Game Day is rejected. Pricing per *Unit Price formula by Category*.

### Provenance Marks

@player
Registered gear carries a **Provenance Mark** — a sigil in its aura naming its
rightful owner. Every merchant spots one at a glance, and even the weakest Detect
Magic reveals it. Honest merchants won't buy marked goods and may report you for
trying. Returning the item to its owner earns a reward — a
small share (*Provenance Return Reward*) of its value, far less than it is worth, but
legal. Carrying or using marked gear openly risks being caught with stolen
property.

@implementation
Stack field `provenance` (the rightful owner's name). Shops refuse to buy a
Stack with non-null `provenance`; the store UI shows the mark to the DM.
Return reward = `floor(Unit Price × Provenance Return Reward)`, paid by the DM.
Detect Magic Tier 0 reveals the mark on a held item. Getting caught is DM
judgment; no mechanic rolls for it.

### Semi-Sentient Weapons

@player
At Tier {{Sentience Tier}} and above, a weapon's magic is dense enough to give it
a will of its own. It chooses whom it serves. In the hands of someone it doesn't
trust, every bonus it would give becomes a penalty of the same size. Earning its
trust is up to you and the DM — and good luck selling a blade that fights its
buyer.

@implementation
Applies to every Weapon Stack with `tier ≥ Sentience Tier`. The bearer is
trusted when their Creature ID is in `trusted_by` (DM-edited). For an untrusted
bearer, every bonus the weapon contributes — Tier-derived bonuses and every
`effects` amount — is applied with its sign flipped; `damage_rider`,
`tier_advantage` and `weapon_modifiers` do not apply. A weapon that is also
dormant gives neither bonus nor penalty.

### Essence Shards

@player
**Essence Shards** are splinters of condensed magic, a crafting component for
enchanting. Each has a Tier. You get them three ways:

- **Sunder Enchantment** breaks a magic item down. The item becomes mundane, and
  you recover shards worth only a small share (*Salvage Ratio*) of its
  enchantment's value.
  This works even on Oathbound and dormant gear, and on the remnants of a magic
  weapon or armor destroyed in the last {{Lingering Essence Window}} minutes —
  so breaking an enemy's sword in the fight doesn't waste it.
- **Condense Essence** draws them from the world, but only at a Place of Power
  during its Confluence, over hours of channeling, and it eats reagents worth
  more than the shards.
- **Reap Essence** tears them out of a slain sentient creature. From Tier
  {{Reaping Corpse Minimum Tier}} it also works on the corpse of one that died in
  the last {{Lingering Essence Window}} minutes. It is forbidden magic: a crime
  everywhere, it stains the caster's aura, and its shards carry a taint any good
  diviner can see.

@implementation
Item Type `Essence shard` (catalog `essence_shard: true`, `tier: [1..5]`).
Unit Price = `Essence Shard Value[tier]`.

*Sunder Enchantment* yield, for an item of Tier `T`:
`shards = floor((Tier Surcharge[T] + sum(every Property.cost)) × Salvage Ratio / Essence Shard Value[T])`,
added as `Essence shard` Tier `T`. The source Stack's Tier becomes 0 and its
Properties, `mana_upkeep` and `sworn_to` are cleared. `provenance` stays — the
steel is still stolen.

**Remnants.** When a magic Weapon or Armor Stack is destroyed by anything other
than Death Shatter or Sunder Enchantment, it is not deleted: it becomes a
remnant (`remnant_at` set to the Timekeeping time of destruction). A remnant has
no use and no price except as a *Sunder Enchantment* target, which yields as
above while `now − remnant_at ≤ Lingering Essence Window` minutes. Sundering a
remnant removes it. A remnant past the window is removed at the next *Cleanup*.

*Reap Essence* yield: shards of the victim's Tier (minimum 1), quantity
`floor(victim Intelligence / 2)`. The victim must have Intelligence ≥
{{Reaping Minimum Intelligence}}. From spell Tier
{{Reaping Corpse Minimum Tier}}, the target may instead be a corpse whose death was within Lingering
Essence Window minutes; the yield is the same. Reaped shards carry `provenance: "reaped"`,
which makes them Stack-distinct from clean shards and unsellable to honest
Shops.

*Condense Essence* yield: DM-set. The Place of Power and its Confluence are
campaign data, not Equipment rules.

## What lives in the next chapter

@player
Gear is only numbers until someone swings it. **Combat** is next: Initiative and turns, the Combat Pool that pays for every attack and defense, and how the Threshold, Bleed, Damage Reduction and Damage Resilience from this chapter turn a hit into wounds.

## Cross-domain interactions

- **Conditions.** Equipment posts Active Effects via Conditions' *Apply Effect* and clears them via *Remove Effects by Prefix*. The `equipment:` Source ID Namespace is Equipment-exclusive — no other domain writes into it. Equipment never reads Effects back; *Reconcile Loadout* is the sole reconciliation primitive.
- **Combat.** Combat calls *Collect Combat Loot* at *End Combat*. Combat reads *Get Weapon Details* during attack-resolution (damage formula, Damage Types, Bleed, Threshold) and *Get Armor Details* during Severity Calculation (Damage Reduction, Resilience, Metal Armor classification).
- **Creatures.** Equipment persists Creature Inventories itself, keyed by Owner ID, and owns the one-Slot-one-Item rule at equip time. From Creatures it reads only what a Creature is: its ID, Tier and proficiencies.
- **Abilities.** Spell catalogs (Effects, Effect Saturation, polarity, `item_only`) are owned by Abilities. Equipment passes spell names through opaquely and lets Abilities raise when a name does not match.
- **Modifiers / Abilities.** Property catalog entries declare Bonus Types by name. Equipment passes them through to Conditions; the canonical list lives in `abilities/abilities_config.yaml` under `Bonus Types List`. The mundane portion of armor is conventionally `Circumstance`; magical enhancements (a +N item) are `Guidance`. Per-Property catalog entries may declare additional Bonus Types as needed.

## Responsibilities

### Owned

- Loading `equipment_config.yaml` and every `loot_tables*.yaml`, `loot.yaml`, `shops.yaml`, `notes_loot.yaml` file.
- Per-Owner Inventory state with Source File tracking.
- Stack Identity, Stack Merge, Cleanup.
- Owner ID conventions and the five Owner kinds.
- Item add / remove / adjust / transfer.
- Unit Price per Category, including Per-Item Tier Surcharge override and Innately Usable multiplier.
- Total Wealth, Debit Wealth (cheapest-first with refund).
- Loot Tables: four Row shapes, Roll Variables (`as:` / `key:` / `when:`), Option Lists, inline Magical Item generation.
- Magical Item generation including the `none` propertyless option.
- Specific Shop refresh and Generic Shop visit.
- Game Day counter and Active Generic Shop expiry.
- Atomic Restock Operation.
- Collect Combat Loot end-of-Combat hand-off and Ground Pile bookkeeping.
- Loot Archive open / claim / close.
- Detail-fetchers (*Get Item Details*, *Get Weapon Details*, *Get Armor Details*).
- Generated Display Name composition.
- Equip-time wiring via *Reconcile Loadout* into the `equipment:` Source ID Namespace.
- Item Consumption: spell lookup, Effect routing, per-form Magic Toxicity, Saturation Gate, Quantity decrement.
- Inscribed Spells: storage, add/remove on books, identity matching.
- Metal Armor classification (per-Item-Type `metal: true`; consumed by Combat via *Get Armor Details*).
- Loot Economy state: Property limit, Oathbound, Mana-Bound upkeep, Provenance Marks, Semi-Sentient trust, Charge Tattoo charges, Essence Shard pricing and Sunder yield. Combat owns resolving Death Shatter.

### Not owned

- **One-item-per-Slot enforcement.** Creatures.
- **Damage formula evaluation.** Combat (Equipment supplies the formula string).
- **Hit Points formula evaluation for armor.** Combat (Equipment supplies the formula string).
- **Mana storage and Mana Max.** Creatures / Conditions.
- **Magic Toxicity storage.** Conditions (Equipment posts, never reads).
- **Spell mechanics (effects, saves, durations).** Abilities.
- **Encumbrance.** No current owner; `weight` is stored on Currencies but not acted on.
- **Per-name Gem pricing.** Gems carry their own `value_in_gold`.
- **Chronicle Timestamp.** Equipment's Game Day counter is independent.

### Unassigned

- **Encumbrance computation.** `weight` is stored on Currencies but the rule is not designed.
- **Validation that Loot Table `item:` references resolve to a real Item Type.** The loader does not cross-check.
- **Validation that Property references on Loot Table rows exist in the Properties catalog.**
- **Cross-config validation** (`tier_hidden_for` Categories real, Material names declared, etc.).
- **Migration if a future Property is named `none`.** The reserved key in `properties_weighted` collides.
- **Combat-driven Durability Damage.** The counter is stored; nothing currently writes it.
- **Removing a Provenance Mark.** Not designed.
- **Crafting.** Essence Shards are priced but the rules that spend them are not designed.
- **Tattoo removal.** A spell is planned; it will have its own drawbacks.
- **Selling price.** Shops buy at DM judgment; there is no sell-price formula.
