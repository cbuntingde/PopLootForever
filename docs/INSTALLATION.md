# Installation

PopLoot Forever installs like any other addon into `World of Warcraft/_forever_/Interface/AddOns/PopLootForever/`. No libraries or other addons are required.

## Requirements

- World of Warcraft: Forever **1.60.1.x** (interface `16001`). Confirm the installed build from the `wowf` row of `World of Warcraft\.build.info` or the first line of `_forever_\Logs\gx.log`.
- No required or optional dependencies. LibForeverUI is not integrated yet.

## Build the runtime ZIP

From the project root (Python 3, no third-party packages):

```powershell
python tools\package.py
```

This writes `dist/PopLootForever-1.2.1.zip` and prints the SHA-256 of every packaged file. The packager asserts that the TOC version matches `Core.lua`, that every TOC-listed file and `LICENSE` is present, that the archive contains only the addon folder, and that every archived file matches its source byte-for-byte.

The archive layout is flat under the addon folder:

```text
PopLootForever/
  PopLootForever.toc
  Core.lua
  UI.lua
  Media/PopLootForever.tga
  LICENSE
```

No GitHub release has been published yet; a local build is the only package available. Use the runtime ZIP, not GitHub's auto-generated "Source code" archives, which include tests, tools and docs.

## Install

1. Close the game client.
2. Extract `PopLootForever-1.2.1.zip` into `World of Warcraft\_forever_\Interface\AddOns\` so that `AddOns\PopLootForever\PopLootForever.toc` exists directly inside `AddOns` (no extra nesting).
3. Start the client, open **AddOns** on the character select or in game, and enable **PopLoot Forever**.
4. Run `/reload` or `/poploot` to open the settings window.

To update later, replace the `PopLootForever` folder with the new build; settings and item lists live outside it in `_forever_\WTF\Account\<account>\SavedVariables\`.

## Verify the install

Compare the installed files with the packager output:

```powershell
Get-FileHash `
  "$env:ProgramFiles(x86)\World of Warcraft\_forever_\Interface\AddOns\PopLootForever\PopLootForever.toc", `
  "$env:ProgramFiles(x86)\World of Warcraft\_forever_\Interface\AddOns\PopLootForever\Core.lua", `
  "$env:ProgramFiles(x86)\World of Warcraft\_forever_\Interface\AddOns\PopLootForever\UI.lua", `
  "$env:ProgramFiles(x86)\World of Warcraft\_forever_\Interface\AddOns\PopLootForever\Media\PopLootForever.tga", `
  "$env:ProgramFiles(x86)\World of Warcraft\_forever_\Interface\AddOns\PopLootForever\LICENSE" |
  Format-List
```

The current 1.2.1 hashes are recorded in [STATUS.md](../STATUS.md); regenerate them with `python tools\package.py` after any source change.

## First run

- Turn on Lua error display while testing: `/console scriptErrors 1`, plus BugSack/BugGrabber if installed.
- Run `/poploot` and confirm the window opens, the quality row and toggles respond, and the version in the footer reads `v1.2.1`.
- Run `/poploot preview` to show the summary pop with sample loot.
- Loot a mixed corpse and confirm wanted items are taken, unwanted items remain, and the pop lists both.
- Check that `/reload` or logout writes `_forever_\WTF\Account\<account>\SavedVariables\PopLootForever.lua` and `PopLootForeverCharDB.lua`.

Live acceptance steps are tracked in [STATUS.md](../STATUS.md); the addon has not yet been verified in game.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Addon missing from the AddOns list | The folder must be `AddOns\PopLootForever\PopLootForever.toc`; check for a double-nested `PopLootForever\PopLootForever` folder or a TOC with the wrong `## Interface:` line. |
| No summary pop | **Pop a summary after each pass** and **Filter my loot** must both be on; the pop fades after a few seconds. Hover it to keep it visible. |
| Loot window stays open | Some slots failed to take (bags full, bind-on-pickup confirmation, another player looting). Shift-loot takes everything; Ctrl opens the window untouched. |
| Auto Loot turned off unexpectedly | That is intentional while the filter is enabled. Run `/poploot off` or `/poploot restoreautoloot` to give control back to Blizzard Auto Loot. |
| Lua errors | Record the exact error text and your client build, then open an issue with the bug report template. |
