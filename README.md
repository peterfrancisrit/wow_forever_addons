# WoW Forever Add-ons

This project creates small add-ons for **World of Warcraft: Forever**. **Priest Shield Bar** shows your remaining shields on yourself and your tank. **Loot Roll Check** shows group loot rolls and adds gear or profession context to Need rolls.

## Download

**ZIP download.** [Download the ZIP](https://github.com/peterfrancisrit/wow_forever_addons/archive/refs/heads/main.zip), then extract it. On Windows, right-click the ZIP and choose **Extract All**.

**If you use Git**, clone the project with this command.

```sh
git clone --branch main https://github.com/peterfrancisrit/wow_forever_addons.git
```

## Install

1. Close WoW Forever. Open the extracted or cloned folder and choose `PriestShieldBar`, `LootRollCheck`, or both.
2. Copy each chosen folder into `World of Warcraft/_forever_/Interface/AddOns/`. The matching `.toc` file and `Core.lua` should sit directly inside each copied folder.
3. Start Forever. At character selection, open **AddOns** and enable **Priest Shield Bar** for your priest or **Loot Roll Check** for the character you play. Group members can use their normal loot interface.

## Use Priest Shield Bar

Cast **Power Word: Shield** on yourself to see your bar. To track the tank too, select them in your party or raid, type `/focus` in chat, and shield them. You can then target an enemy while both bars update. Repeat `/focus` on a new tank to switch, or type `/clearfocus` to stop tracking the tank.

The number shows remaining absorb points. A full bar represents that character’s maximum health. **Total absorb** means the number includes shields from all sources. **Shield unavailable** means the game can’t currently provide a reading.

## Use Loot Roll Check

The panel opens when the game reports a new group loot roll. It shows each player's choice, roll number, and the winner as the game reports them. Drag the panel to move it, use **<** and **>** to switch drops, and scroll for more players. Use `/lrc` to open or close it. Use Blizzard's normal buttons to roll.

- **Item level +/−** compares the drop with readable equipment in the same slot. Hover over the row to see the inspected item. Rings, trinkets, and weapons are left to manual comparison. Item level alone cannot establish an upgrade.
- **Should've Greeded** marks an armor type above the class's equip limit. Gear inspection runs for Need rolls on the selected drop when the player is in range and you're out of combat.
- **Profession recorded** shows another player's highest recorded skill. **Unverified** means the add-on couldn't confirm their current skill. A recorded skill doesn't establish whether they still have the profession or know the recipe.

### Forever acceptance checks

- Record version, build, and interface with `/run print(GetBuildInfo())`. Check the panel against Blizzard's loot history for Need, Greed, Pass, a pending roll, and a winner. Roll on two copies of the same item and reload during a roll.
- Compare a single-slot upgrade and downgrade. Inspect in range, out of range, during combat, and after combat. Check a ring or weapon for the manual comparison label.
- Test a tradeable recipe with a trained player, an untrained player, and one who dropped the profession. Compare the recorded value against their current skill and confirm whether Need is available under the chosen loot method.
