# MVSM UI Forever

All-in-one interface and utility addon for WoW Forever (1.60.1, Interface 16001): battleground PvP, healing frames, bags, auction house, guide, farming, map and a single look across every window.

[Português](README.md) | **English**

Author: Mauri. Version: 1.2.1.

**Status:** the API it uses was checked against the Forever client code and everything was tested in a simulation. It has not been tested in-game yet.

## Screenshots

Taken in MVSM UI for Retail, with the Comic book theme. The look is the same; the content and layout of some screens differ in Forever.

![Interface](media/01-interface.jpg)

| | |
|---|---|
| ![Window and portrait borders](media/02-molduras.jpg)<br>Window and portrait borders | ![Theme, font and textures](media/03-visual.jpg)<br>Theme, font and textures |
| ![Character](media/04-personagem.jpg)<br>Character (stats and layout differ in Forever) | ![Transmog sets](media/05-conjuntos.jpg)<br>Transmog sets |
| ![Bags](media/06-bolsas.jpg)<br>Bags (the expansion filter and tag are Retail only) |   |

## What it does

### PvP

- Tab targets only players in battlegrounds and open-world PvP combat.
- Queue: waiting time on screen, countdown to accept, and a sound when it pops and when it is about to expire.
- Big debuffs: crowd control as a large icon on you and your party.
- Healing frames for groups of up to 5, as a healer: health, incoming heals, shields, your HoTs, what you can dispel and range. To heal by clicking, use the game's own Click Casting.
- Party order: you on top, in the middle or at the bottom, with keys to target each position.
- Talents: choose which set (primary or secondary) to use in battlegrounds, dungeons and the world, get a reminder on arrival and switch with one click.
- Nameplates: texture, color, health, target and focus marks, class icon, important totems, colored casts and debuffs by spell ID.
- Glow on a ready trinket.

### PvE and farming

- Guide (`/mvsm guide`): order for the zone's quests, recipes that still give skill points and where you have gathered each material. It all comes from game data, with no scripted route.
- Gold farming (`/mvsm farm`): session with gold, loot and value per hour, herb and ore spots on the map and minimap, and a route for the zone.
- Quick travel (`/mvsm travel`): hearthstone, engineering devices and mage, shaman and druid teleports and portals, with cooldowns.
- Reputation (`/mvsm rep`): what is left for each faction and for your PvP rank, plus open daily and weekly quests.
- Dialogue and quests: numbered answers, one key to accept and turn in, larger text and compared rewards.
- Group filter next to the Group Finder list: age, a spot for you, healer, tank, class and solo players.

### Items and character

- Item upgrades: compares a piece with the one you wear, for the role you pick, using Forever stats and the ranged slot. Alerts on loot and marks bags and tooltips. The starting weights are estimates and can be changed or pasted.
- Single bag window with search and your other characters' items.
- Reagents: shows in the tooltip which professions use the item. Open each profession once so it can learn.
- Auction house: full scan, price history, shopping lists, selling, batch selling, my auctions and recipe costs.
- Characters (`/mvsm chars`): level, item level, PvP rank, Honor and gold for each one.
- Character: stats, item level and durability on each slot and a glow in the rarity color.
- Gold target: when you open the bank, deposits what is above your chosen amount and withdraws what is missing, when the game makes the account bank available.
- Conveniences: sells junk, repairs, fast loot, quests and duels.
- Collections and transmog sets: PvP mounts, favorite toys first, filters and a wish list.

### Interface

- Modern look on every game window, with your choice of accent color, font and texture. It can be turned off per window group.
- Themes: MVSM, Comic (with original comic textures) and Pixel.
- Window background texture, under the Modern interface button: 20 original textures shown as thumbnails, in the accent color and in three strengths. It applies right away to every window the addon styles, including the character window (C key). By default it follows the bar texture.
- Borders, in the Borders tab of the same button: eight original designs for the windows and, separately, for the player, target and focus portraits. Off by default.
- Separate rows and columns: each list row becomes an outlined block, the left menu gets its own color and margin, and the selected item takes the accent color. On the character screen each stat has its own block.
- Game unit frames: class color, texture, no-portrait layout, large health, cast time and cast bars for party and pet.
- Action bars, cooldown ready pulse, combat text, info bar and the game's damage meter in the same look.
- Edit mode (`/mvsm unlock`), movable game windows and a lock on the addon's own windows.
- Chat with clickable links, copy and short channel names ([2] instead of [2. Trade]; off by default), saved whispers and friends in groups.
- Waypoints (`/way x y name`) with an arrow.
- Graphics per place, one-click profiles, addon errors (`/mvsm bugs`), minimap icon and a sorted addon list.

Each module can be turned on and off, and stops by itself when another known addon doing the same job is enabled.

## In MVSM UI for Retail but not here

| Module | Reason |
|---|---|
| Voice alerts, healer range warning, arena frames, DR, burst, ally kicks and trinkets, arena timer, arena combat log, rating panel, `/gg` | Forever has no arena or rated PvP. |
| Mythic+ timer, Delves and world quests | This content does not exist in Forever. |
| Great Vault, Conquest, gems and PvP item level | These systems do not exist in Forever. |
| Group region | Forever does not report realm names. |
| Builds by code | Forever uses two talent sets. The module was rebuilt for that. |
| Item expansion | There is a single expansion. The reagent part stayed. |

## Companion folders

| Folder | What it is | License |
|---|---|---|
| `MVSM-UI_BGE` | copy of BattleGroundEnemiesFixed, by RBGDEV (`/bge`), with the Brazilian Portuguese texts completed | GPL (`LICENSE` and `CREDITS-MVSM.txt`) |
| `MVSM-UI_Waypoint` | copy of WaypointUI, by AdaptiveX | GPLv3 (`CREDITS-MVSM.txt`) |

MVSM UI Forever is by Mauri, under the GPLv3. Third-party libraries and fonts: `Libs/LICENCAS.txt` and `Fonts/LICENCAS.txt` in the addon folder.

## Installation

1. Copy `MVSM-UI-FOREVER`, `MVSM-UI_BGE` and `MVSM-UI_Waypoint` to `World of Warcraft\_forever_\Interface\AddOns`.
2. Close and reopen the game. A `/reload` is not enough for new files.

## Commands

| Command | What it does |
|---|---|
| `/mvsm` | Opens or closes the window (the first time, the module picker). |
| `/mvsm install` | Picks the modules. |
| `/mvsm unlock` | Edit mode. |
| `/mvsm bags` | Opens the bag window. |
| `/mvsm guide` | Opens the leveling, profession and farming guide. |
| `/mvsm farm` | Opens the farming session. |
| `/mvsm travel` | Opens quick travel. |
| `/mvsm rep` | Opens reputation and dailies. |
| `/mvsm chars` | Opens the character panel. |
| `/mvsm bugs` | Opens the addon errors. |
| `/mvsm module` | Turns a module on or off; type `/reload` afterwards. `/mvsm help` lists the names. |
| `/way x y name` | Marks a spot. |
| `/bge` | Opens the MVSM BGE options. |
