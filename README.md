# WoW Forever Add-ons

This project creates small add-ons for **World of Warcraft: Forever**. The first, **Priest Shield Bar**, shows how much damage your shields can still absorb on you and your tank. Only the priest needs to install it.

## Download

**ZIP download.** [Download the ZIP](https://github.com/peterfrancisrit/wow_forever_addons/archive/refs/heads/main.zip), then extract it. On Windows, right-click the ZIP and choose **Extract All**.

**If you use Git**, clone the project with this command.

```sh
git clone --branch main https://github.com/peterfrancisrit/wow_forever_addons.git
```

## Install

1. Close WoW Forever. Open the extracted or cloned folder and find `PriestShieldBar` inside.
2. Copy the whole `PriestShieldBar` folder into `World of Warcraft/_forever_/Interface/AddOns/`. To check the copy, open `AddOns/PriestShieldBar/`. You should see `PriestShieldBar.toc` and `Core.lua` directly inside.
3. Start Forever. At character selection, open **AddOns**, enable **Priest Shield Bar** for your priest, and enter the game.

## Use Priest Shield Bar

Cast **Power Word: Shield** on yourself to see your bar. To track the tank too, select them in your party or raid, type `/focus` in chat, and shield them. You can then target an enemy while both bars update. Repeat `/focus` on a new tank to switch, or type `/clearfocus` to stop tracking the tank.

The number shows remaining absorb points. A full bar represents that character’s maximum health. **Total absorb** means the number includes shields from all sources. **Shield unavailable** means the game can’t currently provide a reading.
