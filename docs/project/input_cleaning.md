# Input cleaning

What the server does with everything a device sends, before it is stored or
shown to anyone. The DM is the server's own machine or a DM device
([device_assignment.md](device_assignment.md)); every other device is a
player's.

## Every request from a player's device

A filter that runs before any route (`lib/routes/input_cleaning.rb`,
`InputCleaning` in `lib/input_cleaning.rb`) cleans the query, the form fields
and the JSON body:

- every text becomes **one line of plain text**: valid UTF-8, each run of
  control characters (line breaks and tabs included) or of `<` and `>` turned
  into one space, the ends trimmed, cut at 2,000 characters. Without `<` and
  `>` no text can open a tag where a page prints it;
- a list or an object keeps its first 2,000 entries, and nothing nested more
  than 12 deep;
- a JSON body must be an object: a list or a bare value is answered `400`
  (`invalid payload`);
- a body over 1 MB is answered `413`.

The DM's requests are left as typed: notes and descriptions carry line breaks
and markup.

The app's debug log and its screenshots (`POST /api/logs`,
`POST /api/screenshots`) are megabytes of lines and pictures, so the filter
leaves their bodies alone and `DeviceLogs` cleans what it writes: each header
label and value is one line, at most 40 lines, and one upload carries at most
10 pictures ([device_logs.md](device_logs.md)).

No answer the server asks a device to send back — an option of an action, a
level-up answer, a Spell's or an Item's name — holds `<`, `>` or a control
character, so the filter changes none of them.

## Per field

| What | Rule |
|---|---|
| New Character | [player_creation.md](player_creation.md) → *What the server checks*: the name's characters and length, known Skills and domains, every other pick against the catalog. |
| A Roll sent to the DM's log (`POST /dm/roll`, open to every device) | Names are one line of at most 200 characters; every number is read as a whole number, and a list, an object or a boolean in its place counts as 0; at most 200 dice and 50 modifiers. |
| A roll a phone asks for (`POST /api/checks`) | The name at most 120 characters; dice, Target Number and starting value read as whole numbers. |
| A Feat's typed Choice | At most 60 letters, numbers and plain punctuation (no Feat asks for one yet). |
| A device's browser name (`User-Agent`) | One line, at most 300 characters. |
| The app's old id (`X-Crimson-Previous-Device`) | Only a server-issued id is taken over; another app's own id is not ([device_assignment.md](device_assignment.md)). |
| A loot pile's forms (Loot, Claim, Give) | The pile named must be one on the ground (`ground:…`): never a Creature's Inventory, the party's or a shop's. Only the DM gives more than the pile holds. |

## What a page prints

`<%= %>` in a view prints as written, so a view escapes any name it prints
(`h`, or `Rack::Utils.escape_html` where a local is called `h`). JSON placed in
an attribute is escaped too: a name with an apostrophe would otherwise end the
attribute.

## Known gaps

- A number sent as a list or an object to the routes not named above fails
  that one request with a `500`; nothing is stored.
- The website's player pages are not tied to one Character: a player's browser
  can equip, discard or level any Creature's sheet that the page can open, and
  a Claim on a loot pile goes to the first Player Character. The Android app's
  routes are tied to the device's own Character.
- Any device can post a Roll under any name, and remove a roll request by its
  id.
