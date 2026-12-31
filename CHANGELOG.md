# Changelog

## 1.2.1 (2026-12-31, unreleased local source)

Analysis, review and hardening pass. Source updated; runtime not updated and not yet verified in game.

### Fixed

- Auto Loot ownership is now stored on the account SavedVariables (`autoLootOff`) instead of per character, matching the account-wide `autoLootDefault` CVar; disabling the filter restores Auto Loot for every character. Added one-time migration (`autoLootClaimMigrated`) from the old per-character flags so a character that never owned the CVar can still restore it, and stopped the migration from re-running every login.
- Legacy Auto Loot notice is now an account-level one-time notice instead of repeating on every character.
- Guarded `SetCVar` behind existence checks and added finite-number validation for saved `minimapAngle` and `toastPos` (NaN, infinity and garbage are repaired on load); copy nested default tables so `toastPos` is not shared between characters; wrap saved minimap angles into 0-360.
- Supported the legacy 10-return `GetContainerItemInfo` shape in stack-room calculation and nil-safe table/legacy `C_Item.GetItemInfo` handling.
- Loot window closing is now state-guarded (`managing`, `opened`, `closing`, pending count) so `LOOT_READY` arriving before `LOOT_OPENED` cannot call `CloseLoot` twice, and a `LOOT_READY`-only pass can still close.
- Normalised nil loot quality/quantity and added an item-link fallback when `GetItemInfoInstant` is unavailable; money/currency entries in the pop are now named.
- Fixed four UI strings containing mojibake ("Â·" instead of "·").
- Guarded item links in SavedVariables and item lists against non-string values (`link:find` crash), and sanitise list links while rebuilding cells.
- Guarded `EllesmereUIDB` against non-table values in the conflict warning.

### Improved

- List box highlight now polls at 10 Hz instead of running an unthrottled per-frame `OnUpdate`.
- Minimap button drag `OnUpdate` is registered on mouse-down and cleared on mouse-up instead of running every frame.
- Unresolved item icons request `C_Item.RequestLoadItemDataByID` once per item ID and refresh when `GET_ITEM_INFO_RECEIVED` arrives.
- Settings window refreshes its controls when shown from Options.
- Added offline Lua 5.1 test suites (`tests/core.lua`, `tests/ui.lua`), a runtime-only ZIP packager (`tools/package.py`), TOC validation, and repository documentation baseline.
- Added documentation: README banner and badges, loot pass flow diagram, clearly labeled concept mockups for the loot pop and settings window, `docs/INSTALLATION.md`, `docs/USAGE.md`, `docs/images/README.md`, and `tools/generate_docs_assets.py`.
- Adopted the MIT License (`LICENSE`) and included it in the runtime ZIP. Repository published on GitHub (`cbuntingde/PopLootForever`) with description and topics; no release or tag yet.

## 1.2.0 (local snapshot, date not recorded)

- Previous version before this review pass. Per-character Auto Loot flags (`turnedOffAutoLoot`) and legacy per-character always/never lists existed and are migrated by 1.2.1.
