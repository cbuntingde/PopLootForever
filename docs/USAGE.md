# Usage

PopLoot Forever filters each loot window as it opens and reports the result in a short summary panel. Everything except the Auto Loot ownership flags is saved per character.

## Entry points

| Action | How |
| --- | --- |
| Open settings | `/poploot`, `/plf`, Esc -> Options -> AddOns -> PopLoot Forever, addon compartment icon, or minimap button left-click |
| Toggle filter | Settings **FILTER ON / FILTER OFF** pill, **Filter my loot** row, `/poploot on` / `off`, or minimap button right-click |
| Move minimap button | Left-drag the minimap button |
| Move the loot pop | Drag its header; the position is saved per character |
| Close settings | Escape or the header X |

## What gets taken

Always, regardless of settings:

- Money and currencies.
- Quest items.
- Bags and keys.
- Items on the character's **ALWAYS TAKE** list.

By setting:

| Rule | Default | Behavior |
| --- | --- | --- |
| Minimum quality | Uncommon | Take items at or above the chosen quality (Poor, Common, Uncommon, Rare, Epic). |
| Take cheap items that sell well | On, `0g 10s 0c` per unit | Low-quality items whose per-unit vendor price meets the threshold are still taken. |
| Profession materials, gems, recipes | On | Trade goods, gems, reagents and recipes are taken regardless of quality. |
| Mage scrolls | On (mages only) | Takes the 17 verified mage-comprehension scroll item IDs; dimmed and inert for other classes. |
| Top up partial stacks | On | If the item already has a partial stack in your bags with room, take it instead of using a new bag slot. |

Exceptions:

- Items on the character's **NEVER TAKE** list are left on the corpse.
- Items whose data is not yet cached (unknown item ID with no price and no quality) are left conservatively until the client caches them; the addon requests item data once per ID and refreshes when it arrives.

## Loot overrides

While a loot window is open:

- **Hold Shift** to take everything normally through Blizzard's auto loot, skipping the filter for that loot.
- **Hold Ctrl** to leave the loot window open and untouched.
- With neither modifier held, the filter runs its normal pass.

## Item lists

Each character has two lists in the **ITEM LISTS** card:

- **ALWAYS TAKE** — always taken, overriding quality and value rules.
- **NEVER TAKE** — never taken, overriding every take rule; adding an item to one list removes it from the other.

Editing:

- Drag an item from your bags onto a box to add it.
- Right-click a slot to remove that item.
- **CLEAR** empties the box for this character.
- Hover a slot for the item tooltip.

Slash equivalents: `/poploot add [item]`, `/poploot ignore [item]`, `/poploot forget [item]`, `/poploot list`.

## The loot pop

After a pass, a small **POPLOOT** panel appears near the center of the screen (saved per character) and fades after a few seconds. Its header reads `took N · left M`; below it, **TAKEN** tiles show what was taken and **LEFT** tiles show what stayed on the corpse. Hover a tile for the item tooltip; hovering pauses the fade. Groups larger than the icon cap show a `+N` count.

Use **Preview the pop** in the settings window or `/poploot preview` to show it with sample loot.

The optional chat report prints one gold-tagged line listing what was left behind.

## Auto Loot ownership

The filter works alongside Blizzard's account-wide Auto Loot CVar (`autoLootDefault`):

- When the filter is enabled, PopLoot turns `autoLootDefault` off and records that claim on the account SavedVariables (`PopLootForeverDB.autoLootOff`).
- Disabling the filter restores Auto Loot.
- `/poploot restoreautoloot` disables PopLoot and turns Blizzard Auto Loot back on.
- The claim is account-wide, so a second character on the same account sees consistent behavior; a one-time migration carries over legacy per-character flags.

## Slash commands

| Command | Effect |
| --- | --- |
| `/poploot` | Open the settings window (also `config`, `options`) |
| `/poploot on` / `off` | Enable or disable the filter |
| `/poploot quality 0-4` | Minimum quality to take (0 Poor, 1 Common, 2 Uncommon, 3 Rare, 4 Epic) |
| `/poploot value N` | Per-unit vendor price threshold in silver; accepts `.` or `,` decimals (`0.05` = 5 copper) |
| `/poploot add [item]` | Always take the item for this character (item link or ID) |
| `/poploot ignore [item]` | Never take the item for this character (item link or ID) |
| `/poploot forget [item]` | Remove the item from both lists |
| `/poploot list` | Print both lists for this character in chat |
| `/poploot preview` | Show the loot pop with sample loot |
| `/poploot restoreautoloot` | Turn PopLoot off and re-enable Blizzard Auto Loot |
| `/poploot help` | Print status and the command summary |

`/plf` is an alias for `/poploot`.

## SavedVariables

| File | Contents |
| --- | --- |
| `_forever_\WTF\Account\<account>\SavedVariables\PopLootForever.lua` | Account-wide Auto Loot claim (`autoLootOff`), notice and migration flags |
| `_forever_\WTF\Account\<account>\SavedVariables\PopLootForeverCharDB.lua` | Filter toggles, `minQuality`, `unitPrice`, `minimapAngle`, `toastPos`, `hideMinimap`, and the per-character always/never lists keyed by `Name-Realm` |

SavedVariables flush to disk on `/reload` or logout. Corrupted or out-of-range values are repaired on load instead of erroring.

## Known limitations

See the [README](../README.md#known-limitations) for the current list. In particular, the addon has not yet been verified in game on 1.60.1.71619, LibForeverUI is not integrated, failed `LootSlot` calls are not retried, and the pop names money without showing the amount.
