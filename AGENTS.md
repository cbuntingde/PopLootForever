# PopLootForever development

- Authoritative source: this repository (`D:\wow-forever-addons\PopLootForever`, public GitHub repo `cbuntingde/PopLootForever`). Runtime files sit at the project root (`PopLootForever.toc`, `Core.lua`, `UI.lua`, `Media/PopLootForever.tga`, `LICENSE`).
- Do not edit the game directory as source. Deployment to `_forever_\Interface\AddOns` requires explicit owner authorization, backup and SHA-256 verification; report source and runtime status separately.
- Target Forever 1.60.1 (interface 16001). Confirm the installed build from `.build.info` / `gx.log` before blaming the addon. Strict Lua 5.1; no global leaks; no mock/placeholder runtime data.
- Keep filtering logic testable without WoW frames; handle both `C_Item.GetItemInfo` shapes and nil/async item data; validate SavedVariables on load; treat health/power/aura payloads as secret (not currently used).
- Auto Loot CVar ownership (`autoLootOff`) belongs on the account SavedVariables (`PopLootForeverDB`); per-character settings and lists belong on `PopLootForeverCharDB`.
- UI follows the Forever house style: LibForeverUI reference when integrated (guarded, `## OptionalDeps: LibForeverUI`, never hard Dependencies) with a working WoW-native fallback. LibForeverUI is not integrated yet; do not declare it in the TOC until the guarded calls exist.
- Run `luac5.1 -p` on runtime and test files, `lua5.1 tests/core.lua`, `lua5.1 tests/ui.lua`, `python tools/package.py`, and the skill TOC validator. Live-test on the actual client before claiming runtime acceptance.
- Update `STATUS.md`, `README.md`, `CHANGELOG.md`, `docs/VALIDATION.md` and the relevant `docs/` guide for substantive changes. Documentation artwork lives in `docs/images/` and is regenerated with `python tools/generate_docs_assets.py`; concept mockups must stay clearly labeled as not screenshots.
- Project license is MIT (`LICENSE`, shipped in the runtime ZIP). Do not commit, push, tag, publish a release or deploy without permission.
