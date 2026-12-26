# MVSM UI Forever

All-in-one interface and utility addon for WoW Forever (1.60.1, Interface 16001): battleground PvP, healing frames, bags, auction house, guide, farming, map and a single look across every window.

[Português](README.md) | **English**

Author: Mauri. Version: 1.6.1.

**Status:** the API it uses was checked against the Forever client code and everything was tested in a simulation. It has not been tested in-game yet.

## Screenshots

Taken in MVSM UI for Retail, with the Comic book theme. The look is the same; the content and layout of some screens differ in Forever.

![Interface](media/01-interface.jpg)

| | |
|---|---|
| ![Window and portrait borders](media/02-molduras.jpg)<br>Window and portrait borders | ![Theme, font and textures](media/03-visual.jpg)<br>Theme, font and textures |
| ![Character](media/04-personagem.jpg)<br>Character (stats and layout differ in Forever) | ![Transmog sets](media/05-conjuntos.jpg)<br>Transmog sets |
| ![Bags](media/06-bolsas.jpg)<br>Bags (the expansion filter and tag are Retail only) |   |

## What's new in 1.6.1

- Reload now works again: the game was blocking the reload asked by the addon.

## What's new in 1.6.0

- Leveling guide rebuilt: a numbered route from where you are, by distance, XP, turn-ins and campaign, with the next quests of the same storyline right below.
- The guide starts when you accept a quest, and the arrow moves to the next step by itself when you complete or turn one in. If you track another quest, it waits.
- Zones tab in the guide: the continent's zones with level, story and quests to pick up. When a zone runs out, the guide points to the next one.

## What's new in 1.5.1

- The MVSM UI borders (Ink, Comic panel, Metal, Gold, Stone, Neon, Corners, Spikes and Alliance) now on the bars too: Frames tab, Border option, for my frame, target, focus, party and raid. The portrait one is chosen in the same tab.
- New border, Alliance: blue with gold trim. For bars, windows, portraits and the minimap.
- Easier to read text on the frames, with outline, shadow and a larger size. The Frames > Text tab changes font, outline, size and how much the bar darkens behind it.
- Resource bar: health uses your class color, and a button puts the bar in the center, below your character. If you never moved it, you are asked on login.
- Critical hit animation: the switch that turns it all off and the one that removes only the animation now have clear names, in PvP > Kills and crits.

## What's new in 1.5.0

- Frames tab under Interface: size and style of your own frame, target, focus, party and raid, all in one place.
- Target and focus have their own bars like yours, with a button to match your frame. If you already used My frame, both start that way. The Big health on target and focus option became this.
- The game's party and raid frames accept 72 × 36 to 144 × 72, the game's own limit. For the party, the MVSM UI frames go from 80 × 28 to 300 × 120.
- Names with surname on frames, nameplates and party casts: only the first name was showing.

## What's new in 1.4.0

- Kill streak: Double Kill, Triple Kill, Multi Kill and Monster Kill when you land the killing blow on a player, with a burst on screen and an announcer. Under PvP, Kills tab.
- Comic-style critical hit callout, with a shout. You can turn off the sound, the burst or the whole callout in the same tab.

## What's new in 1.3.2

- Cooldown seconds on the bar buttons: the game's own option now comes turned on. To turn it off: Options > Action Bars > Show Numbers for Cooldowns.
- Game options: the raid frame preview has its own space, with no lines running behind it.

## What's new in 1.3.1

- My frame, under Interface: health and resource bars on your unit frame in any size, pulling the corner on screen, with a choice of border, color, text and portrait.
- The guide opens by itself when you accept a quest. In combat it waits for the fight to end; you can turn it off in the Guide tab.
- Borders on the minimap too: the eight designs, under Modern interface > Minimap border.
- Fixed the blocked action and unit frame health errors in combat: the addon code no longer touches the game menu, tooltips and character screen.
- Clicking honor or currencies on the info bar opens the character screen, no longer the currency tab directly.

## What's new in 1.3.0

- Copy profile: each character has a profile per talent set that saves itself, and one click copies the whole interface, with bars, keys and macros, to another. Changes apply to that character only or to the account.
- Class resource bar: the game's own, with the addon's look.
- Bar buttons change color when out of range or out of resource.
- Cursor ring with the global cooldown and your cast.
- Game patches (`/mvsm patch`): what changed in Forever since launch, PvP and classes first.
- Info bar: a new whisper notice that opens the conversation with a click.
- Graphics by location: the suggestion now uses the light profile in dungeons too.
- About page (`/mvsm about`) and a new Action Bars menu, with everything about the bars.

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

- Guide (`/mvsm guide`): numbered quest route, with the next ones of the same storyline and the next zone at your level, recipes that still give skill points and where you have gathered each material. It all comes from game data, with no scripted route. It opens by itself when you accept a quest, outside combat and instances (you can turn it off).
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
- Borders, in the Borders tab of the same button: nine original designs for the windows and, separately, for the player, target and focus portraits and the minimap. Off by default.
- Separate rows and columns: each list row becomes an outlined block, the left menu gets its own color and margin, and the selected item takes the accent color. On the character screen each stat has its own block.
- Frames, under Interface > Frames: own health and resource bars on your unit frame, the target and the focus, with the width and height you choose (with buttons or by pulling the corner on screen), border, color, texts and an optional portrait. The party and raid frames also change size and border there; the game's own party and raid frames accept 72 × 36 to 144 × 72 and are saved to Edit Mode. The game's bars stay underneath, transparent, and take the click. The click area only changes out of combat. Only tested in simulation.
- Game unit frames: class color, texture, no-portrait layout, large health on target and focus, cast time and cast bars for party and pet.
- Action bars, cooldown ready pulse, combat text and the game's damage meter in the same look.
- Copy profile: each character and talent set has a profile that saves itself a few seconds after every change. One click copies the addon settings, the Edit Mode layout, the game settings the addon touches, the bars, the keys and the macros to another character, and you choose what goes. Within a class the copy is exact, with each spell at the rank the character has; across classes, kick, defensives, stun, CC, mobility, dispel, purge and burst go to the same buttons (the spell list was written by hand and not checked in game yet: a wrong one is simply not moved). Undo restores what was there before. Changes can apply to one character only or to the whole account.
- Kills and crits: counts your killing blows on players until you die (or only quick ones, up to 15 seconds apart) and calls out critical hits on your target. The combat log is closed to addons: in a group, a crit is credited to you when it lands right after your own spell, and it can be wrong. Only tested in simulation.
- Button colors: the icon turns red when out of range and blue when out of resource, on bars 1 to 8, in colors you choose.
- Resource bar: the game's own personal bar (health, mana, rage or energy, and the Rogue and Druid combo points), with the addon's texture and font. It is turned on once; after that your choice stands.
- Cursor ring: a circle to find the mouse in a fight, with the global cooldown and your cast around it.
- Info bar: gold, new whisper notice (click to open the conversation), Honor, currencies, bags, durability, location, FPS and latency, experience and clock.
- Game patches (`/mvsm patch`, or the button in the side menu): our own summary of the official Forever notes and hotfixes, PvP and classes first, with the link to copy. It ships inside the addon and is updated with each version.
- Edit mode (`/mvsm unlock`), movable game windows and a lock on the addon's own windows.
- Chat with clickable links, copy and short channel names ([2] instead of [2. Trade]; off by default), saved whispers and friends in groups.
- Waypoints (`/way x y name`) with an arrow.
- Graphics per place, one-click profiles, addon errors (`/mvsm bugs`), minimap icon and a sorted addon list.

Each module can be turned on and off, and stops by itself when another known addon doing the same job is enabled.

## In MVSM UI for Retail but not here

| Module | Reason |
|---|---|
| Voice alerts, healer range warning, arena frames, DR, burst, ally kicks and trinkets, arena timer, arena combat log, rating panel, `/gg` | Forever has no arena or rated PvP. |
| Rated match analysis | Forever has no arena or rated PvP. |
| WoW Token price | Forever has no WoW Token. |
| Mythic+ timer, Delves and world quests | This content does not exist in Forever. |
| Great Vault, Conquest, gems and PvP item level | These systems do not exist in Forever. |
| Group region | Forever does not report realm names. |
| Builds by code and copying the target's build | Forever uses two talent sets. The module was rebuilt for that. |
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
| `/mvsm patch` | Opens the game patches summary. |
| `/mvsm about` | Opens the About page: project idea, version, news and credits. |
| `/mvsm module` | Turns a module on or off; type `/reload` afterwards. `/mvsm help` lists the names. |
| `/way x y name` | Marks a spot. |
| `/bge` | Opens the MVSM BGE options. |
