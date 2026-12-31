# Brainstorm / improvement ideas

Ranked by likely player value and risk. None of the larger ideas are implemented; they are parked for owner approval.

## High value

1. **LibForeverUI optional integration** — build window, toggles, buttons and lists through `LibForeverUI:NewContext({ style = "signature" })` when `LibForeverUI.API_VERSION == 1`, keep the existing frames as the fallback, declare `## OptionalDeps: LibForeverUI`, and add a stubbed-library run plus a real-library run to the UI tests. Current UI is already dark/gold but is not the approved house library.
2. **Failed-slot handling** — hook `LOOT_SLOT_CHANGED` / `LOOT_BIND_CONFIRM` and re-check pending slots after a short delay; if `LootSlot` did not clear a slot (bags full, item bound, loot taken by another player), stop waiting instead of leaving the window open with stale pending state.
3. **Auto Loot CVar drift detection** — register `CVAR_UPDATE` (or check on `LOOT_OPENED`) so re-enabling Blizzard Auto Loot mid-session is noticed and announced rather than silently taking everything until next login.
4. **Unknown-item handling option** — decide what to do with items whose data is not yet cached and have no link quality/price: current behavior is conservative (leave them). Consider "take unknown, evaluate later", or queue slots briefly waiting for `GET_ITEM_INFO_RECEIVED` before the first pass.

## Medium value

5. **Money in the pop** — show the actual copper/silver/gold amount taken (using currency texture and per-slot amounts from the loot slot info) instead of a single "Money" entry.
6. **Per-account item lists option** — lists are per character today; an account-wide toggle per list would help players who level alts.
7. **Pause keybinding** — a keybinding to toggle the filter without opening settings, and maybe a temporary "disable for this corpse" Ctrl-loot hint in the pop.
8. **Window position persistence** — remember the settings window position and a user-adjustable UI scale or compact mode for the settings window.
9. **More rules** — recipes already covered; consider: always-take items that are upgrades for the current character (needs careful class/level checks), quest starter items only, disenchantable greens, pickpocket/box currency, ammo/reagents by class.
10. **Pop UX** — hover summarises stack totals; click a taken item to show item tooltip; test with longer item names and non-English locales.

## Lower value / maintenance

11. **Localization** — extract strings with a small `L` table keyed by zhCN/ruRU etc. if the player base needs it.
12. **List sharing/export** — simple import/export strings for always/never lists.
13. **Combat-loot behavior check** — verify `LOOT_OPENED` / `LOOT_READY` event ordering and taint while in combat and with grouped loot (Boss/need/greed frames should be left alone).
14. **Test expansion** — simulate `LootSlot` failures, `LOOT_SLOT_CHANGED`, and a second loot window opening before the first closes.
