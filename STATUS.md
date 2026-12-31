# Status

- **Version:** 1.2.1 (local source; GitHub repository published, no release or tag, not installed in game).
- **Target:** World of Warcraft: Forever, interface 16001. Installed client re-confirmed at 1.60.1.71619 on 2026-12-31 from `World of Warcraft\.build.info` (`wowf` row) and `_forever_\Logs\gx.log`.
- **Canonical source:** `D:\wow-forever-addons\PopLootForever`, GitHub `cbuntingde/PopLootForever` (`main`).
- **License:** MIT (`LICENSE`, included in the runtime ZIP).
- **Runtime:** NOT updated. `_forever_\Interface\AddOns\` contains no `PopLootForever` folder; nothing was deployed.

## Offline verification (run 2026-12-31, Lua 5.1.5 and Python on Windows)

| Check | Result |
| --- | --- |
| `luac5.1 -p Core.lua UI.lua tests/core.lua tests/ui.lua` | OK |
| `lua5.1 tests/core.lua` | 132 passed, 0 failed |
| `lua5.1 tests/ui.lua` | 125 passed, 0 failed |
| `validate-toc.py PopLootForever.toc` | OK `[16001]` |
| `python tools/package.py` | `dist/PopLootForever-1.2.1.zip`, 188,248 bytes, 5 runtime files, namelist/testzip/SHA-256 verified |
| `python tools/generate_docs_assets.py` | `docs/images/` banner PNG/SVG, flow SVG, pop and settings concept mockups regenerated |

Package SHA-256 (source == ZIP entries):

- `PopLootForever.toc`: `1c723466a534b63472340880f5a07829324f2b6316b87410281134d03e903085`
- `Core.lua`: `e1569c9a71067feb4e38bd74864745bf68d8a5ba38d76a7091d84cb0cfd83461`
- `UI.lua`: `6f3335c755a8a0dca6ec2fa32173581ed5cde0919476466366fb42b6a385b058`
- `Media/PopLootForever.tga`: `8f25a36514dc843f5b7d462106ceeedf0aee0525a41dd19255cb0a23290cde91`
- `LICENSE`: `3b33f8e02f60f40fb4abf60a74f9e093eba6af8ec3e9581773bb84f6edfa8e41`

## Pending in-game checks (require the user)

1. Install the ZIP to `_forever_\Interface\AddOns\`, run `/console scriptErrors 1` (or BugSack/BugGrabber), `/reload`, login.
2. Loot a mixed corpse (money, quest item, gear, gray trash): confirm wanted items are taken, unwanted left, pop shows both, window closes when handled.
3. Confirm `GetLootSlotInfo` slot shape on 1.60.1.71619: `/dump GetLootSlotInfo(1)` while a loot window is open (expect 10 returns ending in `isActive, isCoin`).
4. Confirm Shift-loot takes all and Ctrl-loot leaves the window open untouched.
5. Confirm `autoLootDefault` CVar is turned off on login when enabled, restored on `/poploot off` and `/poploot restoreautoloot`, and that a second character on the same account behaves consistently.
6. Check `_forever_\WTF\Account\<account>\SavedVariables\PopLootForever.lua` and `PopLootForeverCharDB.lua` after `/reload`: account `autoLootOff`, per-character settings and lists persist and load without repair messages.
7. Settings window, item-list drag-drop and right-click removal, preview pop, minimap drag/toggle/open, addon compartment click, Esc close, and the Options category OnShow refresh.
8. Verify item data shape for `C_Item.GetItemInfo` (multi-value vs table) and async uncached items on this build.
9. Capture genuine Forever 1.60.1 screenshots for `docs/images/` (settings window, loot pop, lists, minimap/compartment) and update `docs/images/README.md` and `README.md`.

## Blockers / open items

- **In-game verification pending** — offline checks only; no live acceptance on 1.60.1.71619 yet.
- **LibForeverUI integration not implemented** — the house design standard calls for optional LibForeverUI with a styled fallback; only a custom fallback exists. `## OptionalDeps: LibForeverUI` must not be declared until the guarded integration exists.
- **No release published** — version 1.2.1 exists only as source and a local `dist/` build; no tag or GitHub release.
- **CI** — GitHub Actions `Validate addon` passed on the initial push (run 52984537696, commit 48eb2e3).

## Next action

Owner: install the built ZIP and run the in-game checks above. After live acceptance, publish 1.2.1 as a GitHub pre-release (or release) with the runtime ZIP attached, then capture genuine screenshots. See `docs/BRAINSTORM.md` for LibForeverUI integration and other parked ideas.
