# WoW Forever Quality-of-Life Add-ons

This project develops small add-ons for **World of Warcraft: Forever**. Each add-on should solve one problem a player can describe in a sentence. The first player request is the basis for **Priest Shield Bar**. After casting Power Word: Shield on myself or the tank, I want to glance at a bar and see how much more damage that shield can absorb.

The first add-on is [Priest Shield Bar](PriestShieldBar/). Live combat verification is pending. The standing instructions for Codex are in [AGENTS.md](AGENTS.md).

## How to build a Forever add-on

**Write the in-game code in Lua**, using syntax compatible with Lua 5.1 and functions supplied by the WoW client. Lua can create the entire panel with `CreateFrame`, native `StatusBar` widgets and `FontString` labels. XML is optional for layouts and templates. A small add-on can load directly from source. CurseForge is an optional distribution channel after a release. [Forever developer’s blueprint](https://github.com/ericosg/wow-forever-addons/blob/main/kb/02-addon-blueprint.md) · [Blizzard’s Lua and XML manifest](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_CompactRaidFrames/Blizzard_CompactRaidFrames.toc)

**Give each add-on its own folder and matching `.toc` file.** The TOC is the manifest WoW reads to identify the add-on and load its files in order. Priest Shield Bar uses `PriestShieldBar/PriestShieldBar.toc` and `PriestShieldBar/Core.lua`. This is a minimal manifest for the documented Forever 1.60.1 baseline. [Working Forever manifest](https://raw.githubusercontent.com/ericosg/wow-forever-addons/main/addons/CharacterJournal/CharacterJournal.toc)

```text
## Interface: 16001
## Title: Priest Shield Bar
## Notes: Shows remaining shield protection for the priest and tank.
Core.lua
```

As the add-on grows, list shared code before files that use it and keep shared state in the add-on’s private table (`local addonName, ns = ...`). If a feature needs persistent preferences, declare a uniquely named `SavedVariables` entry in the manifest and initialize it when `ADDON_LOADED` fires for this add-on. Create display frames once and refresh them on relevant events. [Forever developer’s blueprint](https://github.com/ericosg/wow-forever-addons/blob/main/kb/02-addon-blueprint.md)

**Check the client before choosing an API.** Run `/run print(GetBuildInfo())` in Forever to capture the version, build and interface number. Start with Blizzard’s generated API definitions and shipped UI code on the `forever` branch. Check the function signature, event payload, restrictions and how a shipped frame uses it. Treat Retail and Classic examples as leads to verify. Record the build that actually passed the in-game test, especially after a patch. [Forever UI source](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns) · [Forever development workflow](https://github.com/ericosg/wow-forever-addons/blob/main/kb/03-workflow.md)

## Priest Shield Bar

On your priest, select the tank in your party or raid and type `/focus`. Cast Power Word: Shield on yourself or the tank. The small panel on the right shows each character’s name, remaining absorb amount and horizontal bar. You can target enemies while both rows update independently. Use `/clearfocus` to remove the tank row.

**A full bar represents that character’s maximum health.** For example, 300 absorb on a tank with 1,200 maximum health fills one quarter of the bar. The number still shows the remaining points if the amount exceeds the bar’s scale. Reloading mid-shield uses the current amount immediately.

The spell name appears when the client supplies a positive first-effect amount on your identified shield aura. **Total absorb** includes shields from every source and appears when the individual amount or aura identity is unavailable. A readable absence of your shield or zero total clears the row. When the client restricts both signals, the row can continue showing the native total, including zero. A disconnected or out-of-sight group focus shows **Shield unavailable** until the client can see it again. The panel hides when both rows clear.

### Shield data and display rules

| Client signal | How to use it |
| --- | --- |
| `UNIT_ABSORB_AMOUNT_CHANGED` | Refresh the affected unit’s row. Read the initial state on login or UI reload as well, so an already-shielded character can appear before the next hit. |
| `UnitGetTotalAbsorbs(unit)` | This is the unit’s combined remaining damage absorption across shields and casters. Label a display driven by it **Total absorb**. Use **Power Word: Shield** for an amount only when that spell and this priest’s contribution can be identified. |
| Restricted combat values | A native `StatusBar:SetValue` can accept a secret value directly. Keep Lua comparisons, arithmetic, text formatting and show/hide decisions independent of that value. A shield-relative fill or percentage needs a verified starting capacity. If capacity is unknown, show a supported amount or an unavailable state. |
| `UNIT_AURA` and aura lookups | Follow the unit’s aura changes only where the client permits inspection. `C_UnitAuras.GetUnitAuraBySpellID` can return no data for a group member on another map. Clear stale readings and distinguish lost visibility from confirmed shield expiry. |

Blizzard’s compact unit frame registers `UNIT_AURA` and `UNIT_ABSORB_AMOUNT_CHANGED` for the unit it displays. Use that pattern for the two rows. The first implementation milestone is to test what each row can show in combat, including overlapping shields. [Blizzard’s compact unit frame](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_UnitFrame/Shared/CompactUnitFrame.lua) · [Forever unit API](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitDocumentation.lua) · [Native status bar API](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleStatusBarAPIDocumentation.lua) · [Aura API](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/UnitAuraDocumentation.lua) · [Priest Shield Forever’s combat test notes](https://www.curseforge.com/wow/addons/shield-forever)

## Install and test a development copy

1. Check that the TOC filename matches its folder and that every listed path exists with the same spelling and case. Run a Lua 5.1-compatible syntax check on the Lua files when available.
2. Copy the add-on folder into the Forever installation. The manifest should land at `World of Warcraft/_forever_/Interface/AddOns/PriestShieldBar/PriestShieldBar.toc`.
3. Start Forever and enable the add-on in the AddOns list. Use `/console scriptErrors 1` and `/reload` to see Lua errors. After editing an existing Lua file, sync the changed file and use `/reload`. Relaunch the client after adding a new add-on folder or changing its manifest. [Maintainer’s development workflow](https://github.com/ericosg/wow-forever-addons/blob/main/kb/03-workflow.md)

| In-game check | Passing result |
| --- | --- |
| Shield yourself while solo. Take one small hit, then wait. Repeat with only the focused tank shielded. | Only the shielded character appears when aura state is readable. Compare the number with the in-game aura amount if available. The absorbed hit reduces the reading and waiting leaves it steady until expiry. Record the label for each unit in combat. |
| Shield the tank and yourself, switch to an enemy, and let the tank take a hit. | Both names remain visible. Only the tank’s bar drops. |
| Let one shield break, let the other expire, then cast a fresh shield. | Each confirmed removal clears its own row. The empty panel hides and the fresh shield displays correctly. |
| Add another absorb effect or another priest’s shield during combat. | Any combined reading is labeled **Total absorb**. No exact per-spell share is inferred. |
| Reload with a shield active, change focus, then let the tank leave the group or move out of sight. | The panel rebuilds from available data, clears obsolete names and values, and handles an unknown starting amount. No Lua errors appear. |

For a test report, record the client build, which unit was shielded, the action taken, the visible result and any Lua error. Keep source-verified API behavior and results observed in game identifiable in release notes.
