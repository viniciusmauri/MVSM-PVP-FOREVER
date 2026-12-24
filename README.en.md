# MVSM UI Forever

All-in-one interface and PvP utility addon for WoW Forever (1.60.1, Interface 16001): player-only Tab, big debuffs, unit frames and nameplates, class-coloured visuals, bags, friends, messages and waypoints. It has not been tested in-game yet.

[Português](README.md) | **English**

Author: Mauri. Version: 1.0.0.

## What it does

- Tab targets only players in battlegrounds and open-world PvP combat.
- Big debuffs: crowd control as a large icon on you and your party.
- Game unit frames: class color, texture, dark borders, class portraits and scale.
- Nameplates: texture, color, health and target/focus marks.
- Action bars, interface edit mode (`/mvsm unlock`) and a visual identity in your class color.
- Modern look for the game windows.
- Character: stats, item level and durability on each slot and a glow in the rarity color.
- Transmog sets, a single bag window, friends in groups and whisper messages.
- Waypoints (`/way x y name`), cooldown ready pulse, combat text and info bar.
- Addon errors, minimap icon and a sorted addon list.

Each module turns itself off when another addon doing the same job is enabled.

Forever has no arena or rated PvP, so this project has no voice alerts, healer range warning, arena frames, DR tracker, arena combat log or rating panel.

## Companion folders

| Folder | What it is | License |
|---|---|---|
| `MVSM-UI_BGE` | copy of BattleGroundEnemiesFixed, by RBGDEV (`/bge`), with the Brazilian Portuguese texts completed | GPL (`LICENSE` and `CREDITS-MVSM.txt`) |
| `MVSM-UI_Waypoint` | copy of WaypointUI, by AdaptiveX | GPLv3 (`CREDITS-MVSM.txt`) |

Third-party libraries: see `Libs/LICENCAS.txt` in the addon folder.

## Installation

1. Copy `MVSM-UI-FOREVER`, `MVSM-UI_BGE` and `MVSM-UI_Waypoint` to `World of Warcraft\_forever_\Interface\AddOns`.
2. Close and reopen the game.

## Commands

| Command | What it does |
|---|---|
| `/mvsm` | Opens or closes the window (the first time, the module picker). |
| `/mvsm install` | Picks the modules. |
| `/mvsm unlock` | Edit mode. |
| `/mvsm bags` | Opens the bag window. |
| `/mvsm bugs` | Opens the addon errors. |
| `/way x y name` | Marks a spot. |
