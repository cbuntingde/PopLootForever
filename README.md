<p align="center">
  <img src="docs/images/banner.png" alt="PopLoot Forever — auto loot filter for World of Warcraft: Forever" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-yellow.svg"></a>
  <a href="https://github.com/cbuntingde/PopLootForever/actions/workflows/validate.yml"><img alt="Validate addon" src="https://github.com/cbuntingde/PopLootForever/actions/workflows/validate.yml/badge.svg"></a>
  <img alt="World of Warcraft Forever 1.60.1" src="https://img.shields.io/badge/WoW%20Forever-1.60.1-orange.svg">
  <img alt="Interface 16001" src="https://img.shields.io/badge/Interface-16001-blue.svg">
  <img alt="Lua 5.1" src="https://img.shields.io/badge/Lua-5.1-blue.svg">
</p>

# PopLoot Forever

**A Forever-native loot filter that takes what matters and pops a short summary of what it took and what it left.**

PopLoot Forever is a Lua 5.1 addon for **World of Warcraft: Forever 1.60.1** (interface `16001`). When a loot window opens it takes money and currencies, quest items, bags and keys, gear at or above your quality threshold, cheap items that vendor well, profession materials, mage scrolls and items that top up a partial stack, then optionally closes the window and shows a small summary panel. Per-character always-take and never-take lists handle the exceptions.

**Version 1.2.1.** Target: Forever 1.60.1 (installed client verified at 1.60.1.71619). Offline checks pass; live in-game checks are still pending (see [STATUS.md](STATUS.md)). Licensed under the [MIT License](LICENSE).

[Installation](docs/INSTALLATION.md) · [Usage guide](docs/USAGE.md) · [Validation](docs/VALIDATION.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

## Contents

- [What it does](#what-it-does)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Slash commands](#slash-commands)
- [Settings window](#settings-window)
- [How a loot pass works](#how-a-loot-pass-works)
- [SavedVariables](#savedvariables)
- [Visuals](#visuals)
- [Known limitations](#known-limitations)
- [Validation and development](#validation-and-development)
- [Project docs](#project-docs)
- [License](#license)

## What it does

| Feature | Details |
| --- | --- |
| Always taken | Money and currencies, quest items, bags and keys. |
| Quality threshold | Take items from Poor to Epic; default Uncommon. |
| Vendor value rule | Optional: take cheap items whose per-unit vendor price meets a threshold (default 10 silver). |
| Profession materials | Optional: trade goods, gems, reagents and recipes are always taken. |
| Mage scrolls | Optional: the 17 verified mage-comprehension scroll item IDs, only for mages. |
| Stack top-ups | Optional: take items that fill a partial stack already in your bags instead of using a new slot. |
| Per-character lists | Always-take and never-take item lists saved per character, edited by drag-and-drop. |
| Shift / Ctrl override | **Shift** while looting takes everything; **Ctrl** opens the window untouched. |
| Auto Loot claim | Turns the account-wide Blizzard Auto Loot CVar off while the filter is enabled and restores it on disable or `/poploot restoreautoloot`. |
| Loot pop | Short-lived panel showing taken and left icons with item tooltips, plus an optional chat line listing leftovers. |
| Entry points | `/poploot` (or `/plf`), Esc -> Options -> AddOns -> PopLoot Forever, addon compartment click, and an optional minimap button. |
| SavedVariables | Per-character settings, quality, vendor price, pop position and item lists; account-level Auto Loot ownership flags. |

## Requirements

- World of Warcraft: Forever 1.60.1.x (interface `16001`).
- No required or optional library dependencies. LibForeverUI integration is not implemented yet.

## Installation

Build the runtime ZIP and extract it so that `PopLootForever/PopLootForever.toc` sits directly inside `World of Warcraft/_forever_/Interface/AddOns/`:

```powershell
python tools\package.py
```

Output: `dist/PopLootForever-1.2.1.zip`. Use the runtime-only ZIP, not GitHub's auto-generated source archives (which include development files).

The installed folder should contain:

```text
_forever_/Interface/AddOns/PopLootForever/
  PopLootForever.toc
  Core.lua
  UI.lua
  Media/PopLootForever.tga
  LICENSE
```

Restart or `/reload` the client and enable **PopLoot Forever** in the AddOns list. Full steps, hash verification and troubleshooting are in [docs/INSTALLATION.md](docs/INSTALLATION.md).

## Usage

Open the window with `/poploot` (or `/plf`), from the addon compartment icon, or from the minimap button (left-click opens, right-click toggles the filter, left-drag moves). Escape closes the window.

While a loot window is open:

- **Shift** takes everything normally through Blizzard's auto loot.
- **Ctrl** leaves the loot window open and untouched.
- Otherwise PopLoot evaluates every slot, takes the wanted ones, closes the window if it was fully handled (when **Close the window when the wanted loot is taken** is on), then shows the pop and/or the chat report.

### Slash commands

| Command | Effect |
| --- | --- |
| `/poploot` | Open the settings window |
| `/poploot on` / `off` | Enable or disable the filter |
| `/poploot quality 0-4` | Minimum quality to take (0 Poor ... 4 Epic) |
| `/poploot value N` | Per-unit vendor price threshold in silver (`0.05` = 5 copper) |
| `/poploot add [item]` | Always take the item (link or ID) |
| `/poploot ignore [item]` | Never take the item (link or ID) |
| `/poploot forget [item]` | Remove the item from both lists |
| `/poploot list` | Show both lists for this character |
| `/poploot preview` | Show the loot pop with sample loot |
| `/poploot restoreautoloot` | Disable PopLoot and re-enable Blizzard Auto Loot |
| `/poploot help` | Show the command summary |

`/plf` is an alias for `/poploot`.

## Settings window

The `PopLoot` window follows the WoW-native dark iron and gold style and has three cards:

- **FILTERING** — the master **Filter my loot** switch, the minimum quality selector (Poor, Common, Uncommon, Rare, Epic), the vendor value rule with gold/silver/copper fields, and the profession materials, mage scrolls and partial stack toggles.
- **LOOT WINDOW & POP** — the summary pop, auto-close, and chat report toggles plus **Preview the pop**.
- **ITEM LISTS** — side-by-side **ALWAYS TAKE** and **NEVER TAKE** boxes for the current character; drag items in from your bags, right-click a slot to remove, or use **CLEAR**.

Defaults: filter on, minimum quality Uncommon, vendor threshold 10 silver, all optional rules and the pop/close/report toggles on.

## How a loot pass works

![Loot pass flow diagram](docs/images/loot-pass-flow.svg)

When a loot window opens, PopLoot evaluates every slot against the rules, takes the wanted slots with `LootSlot`, closes the window when fully handled and "Close" is on, then shows the pop and/or a chat line listing what was left. Items whose item data is not yet cached (unknown item ID with no price and no quality) are handled conservatively until the client caches them.

## SavedVariables

- Account: `_forever_\WTF\Account\<account>\SavedVariables\PopLootForever.lua` — account-wide Auto Loot claim flags and migration markers.
- Per character: `_forever_\WTF\Account\<account>\SavedVariables\PopLootForeverCharDB.lua` — settings, `minQuality`, `unitPrice`, `minimapAngle`, `toastPos`, and the always/never lists keyed per character.

SavedVariables flush to disk on `/reload` or logout.

## Visuals

### Concept illustrations (not in-game screenshots)

These images are original, clearly labeled concept illustrations generated from the addon's documented layout and palette by `tools/generate_docs_assets.py`. They are illustrations only, not in-game screenshots or runtime validation. Genuine Forever 1.60.1 screenshots remain pending; see [docs/images/README.md](docs/images/README.md).

![Loot pop summary concept mockup](docs/images/pop-concept.png)

![Settings window concept mockup](docs/images/settings-concept.png)

The runtime icon lives at `Media/PopLootForever.tga` (also shown in the banner and mockups). The banner, diagrams and mockups in `docs/images/` are development documentation assets and are not part of the addon package.

## Known limitations

- Not yet verified in game on 1.60.1.71619; the `GetLootSlotInfo` return shape and `C_Item.GetItemInfo` shape used here come from the 1.60.1.70938 extracted FrameXML with guarded fallbacks.
- Does not integrate LibForeverUI yet; the UI is a custom WoW-native styled fallback. `## OptionalDeps: LibForeverUI` is not declared because the library is not called.
- No `LOOT_BIND_CONFIRM` / `LOOT_SLOT_CHANGED` handling: if `LootSlot` fails for a slot, the loot window may stay open.
- Auto Loot CVar is re-checked on enable/disable and login; if Auto Loot is turned back on from game settings mid-session, PopLoot does not notice until the next login or toggle.
- Money is shown as "Money" in the pop without the amount.
- English (`enUS`) strings only.

## Validation and development

Offline checks (run 2026-12-31 on Lua 5.1.5 and Python, Windows):

```powershell
luac5.1 -p Core.lua UI.lua tests/core.lua tests/ui.lua
lua5.1 tests/core.lua      # 132 passed, 0 failed
lua5.1 tests/ui.lua        # 125 passed, 0 failed
python tools/package.py    # verifies dist/PopLootForever-1.2.1.zip
python tools/generate_docs_assets.py
```

TOC validation uses the `wow-forever-addons` skill's `scripts/validate-toc.py`. GitHub Actions runs the same Lua 5.1 syntax checks, both test suites and the packager on every push and pull request (`.github/workflows/validate.yml`).

Offline checks do not prove in-game behavior. Outstanding live checks are listed in [STATUS.md](STATUS.md) and [docs/VALIDATION.md](docs/VALIDATION.md). Before reporting an issue, reproduce with `/console scriptErrors 1` (or BugSack/BugGrabber) and include your client build from `.build.info` / `gx.log`.

## Project docs

- [docs/INSTALLATION.md](docs/INSTALLATION.md) — build, install, verify and troubleshoot.
- [docs/USAGE.md](docs/USAGE.md) — settings, lists, commands and loot behavior.
- [docs/VALIDATION.md](docs/VALIDATION.md) — API references, data sources, dates and asset provenance.
- [docs/BRAINSTORM.md](docs/BRAINSTORM.md) — prioritized improvement ideas.
- [docs/images/README.md](docs/images/README.md) — documentation artwork index and screenshot plan.
- [STATUS.md](STATUS.md) — current state, exact verification results and pending live checks.
- [CHANGELOG.md](CHANGELOG.md) — version history.
- [CONTRIBUTING.md](CONTRIBUTING.md) — development setup, checks and rules.
- [SECURITY.md](SECURITY.md) — supported versions and reporting guidance.
- [AGENTS.md](AGENTS.md) — project engineering rules for automated contributors.

## License

[MIT License](LICENSE) © 2026 Chris Bunting.

No Blizzard code, FrameXML or art is copied into or redistributed with this addon. The addon icon and documentation artwork are original project assets; see [docs/VALIDATION.md](docs/VALIDATION.md) and [docs/images/README.md](docs/images/README.md).
