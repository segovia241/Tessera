# Tessera roadmap

Tessera is a new RPG maker: the generic `rpg` part (runtime `addons/tessera_runtime`, the app's
editor) has to do what a modern RPG maker does, and the optional Pokémon module (`pokebw2`) what a
Pokémon Essentials kit does. This roadmap measures Tessera against two references:

- **RPG Maker MZ** for the generic part: database, events, maps, battle, menus, deployment.
- **La Base de Sky** (Pokémon Essentials v21 in Spanish, `~/Documents/GitHub/LA BASE DE SKY`,
  its scripts in `Data/Scripts/<folder>`) for the Pokémon module.

It stands apart from `POKEBW2_ROADMAP.md`, which follows the B2W2 decompilation system by system.
Fidelity rules do not change: the look, the sounds and what the player sees follow pokebw2
(`docs/work/METHOD.md`); Sky is the reference for **which systems** a Pokémon fangame needs, not for
how they look.

**Status** (2026-12-02, from the code and the docs, not from playing each system):

| Status | Meaning |
|---|---|
| done | Works in a game made by Tessera. |
| partial | Exists, with the part named in the notes missing. |
| missing | Nothing found in the code. |
| unchecked | Something with that name exists; whether it does the whole job was not checked. |

**Priority**: `core` a complete game needs it; `full` expected in a finished game; `extra` a
feature some games use.

---

## Part A. The generic RPG maker (RPG Maker MZ)

### A1. Project and editor

| Feature | MZ | Tessera | Priority | Notes |
|---|---|---|---|---|
| Project manager (new, open, templates) | yes | done | core | `TProjectManagerScreen`, templates `game_base` and `pokebw2`. |
| Map editor: tiles, layers, fill, undo, resize | yes | done | core | `docs/dev/MAP_EDITOR.md`. |
| Autotiles (A1–A4 style: water, walls, floors that join) | yes | missing | core | Tiles are placed one by one; water is now a surface (`TWaterView`). |
| Regions (numbered cells for encounters and scripts) | yes | partial | full | Collision and behaviours are painted; no free region ids for scripts. |
| Map connections and world view | no (MZ: map tree) | partial | full | Connections per map (`TMapConnections`); no region overview. |
| Map tree (maps in folders, parent map) | yes | unchecked | core | The editor lists maps; folders not checked. |
| Event editor with pages | yes | partial | core | Events are placed and edited (`TEventInspector`); no page list with conditions (A2). |
| Database editor (A4) | yes | missing | core | Only the Pokémon module's panels (Creatures, Trainers, Marts, Encounters). |
| Character generator (faces, walking sprites, battlers from parts) | yes | missing | full | |
| Resource manager (import/preview images and sounds) | yes | partial | core | Species art and bulk import; music loop tool; no general importer for sheets, tilesets, sounds. |
| Plugin manager (enable, order, parameters) | yes | partial | full | Modules (`TModuleRegistry`) and registries (`TScript.register`, `TStartMenu.register`...); no per-project plugin list with parameters. |
| Playtest from the editor | yes | partial | core | `TProjectRunner` runs the project on desktop (the game starts only after an import that exits with 0; a crashed import is run once more, then the editor says so: the engine sometimes crashes on a project's first import, `tests/app/test_project_runner.gd`); not on mobile; no start at the current cell. |
| Test battle from the database | yes | missing | full | The debug menu starts wild battles. |
| Event search (by switch, variable, text) | yes | missing | full | |
| Script editor with highlight and errors | no (JS plugins) | missing | core | `.pks` scripts are written outside the app. |
| Text and translation editor | no | missing | core | CSV keys (`keys,en,es`) edited outside the app; Languages panel exists. |
| Project doctor (unreachable maps, unpaired warps, missing texts) | no | missing | full | |
| Deployment: Android | yes | done | core | `tools/build/export.sh`, release pre-releases. |
| Deployment: Windows, Linux, macOS | yes | unchecked | core | A desktop export was made for the PvP test; no preset in the template. |
| Deployment: Web, iOS | yes | missing | full | |
| Project icon and app name per game | yes | missing | core | The exported game has no icon ("No project icon specified"). |
| Editor on the phone | no | partial | core | Tessera's own goal: the app runs on Android; playing from it does not (deferred). |

### A2. Events and scripting

| Feature | MZ | Tessera | Priority | Notes |
|---|---|---|---|---|
| Event pages chosen by conditions (switch, variable, self switch, item, actor) | yes | missing | core | One script per event; conditions are written inside it. |
| Triggers: action button, player touch, event touch | yes | done | core | Talk, coord triggers, NPC touch (`TesseraScriptTrigger`). |
| Triggers: autorun, parallel | yes | partial | core | Map scripts on load/enter/frame (`TesseraMapScripts`); no per-event autorun/parallel page. |
| Switches, variables | yes | done | core | `TGameState` flags and vars. |
| Self switches | yes | partial | core | Per-map flags; not per event. |
| Common events | yes | missing | core | Scripts can be called; no list of common events run by a switch. |
| Script language | no (event list + JS) | done | core | Poryscript `.pks` compiled to `TScript`. |
| Messages, choices, text speed | yes | done | core | `TMessage`, `multichoice`, `yesnobox`. |
| Message face/portrait and name box | yes | partial | core | Name box (`namebox`); no face picture. |
| Text codes (variable, actor name, colour, icon, money window) | yes | unchecked | core | Placeholders exist; the set was not compared. |
| Number input, select item | yes | partial | core | Shop quantity screen only; no script command. |
| Scrolling text | yes | missing | full | |
| Flow: conditional branch, loop, label/jump, wait | yes | done | core | |
| Timer | yes | missing | full | |
| Party: gold, items, members | yes | done | core | Money and item commands; party through the Pokémon module. |
| Movement: transfer, move route, set location, scroll map | yes | done | core | `warp`, `applymovement`, camera commands. |
| Character: transparency, animation, balloon, erase, followers | yes | partial | core | Emotes, show/hide, followers; no on-map animation command for any event. |
| Pictures (show, move, rotate, tint, erase) | yes | missing | core | |
| Screen: fade, tint, flash, shake, weather | yes | done | core | `fadescreen`, `TScreenEffects`, `camerashake`, `setweather`. |
| Audio: BGM, BGS, ME, SE, fade | yes | partial | core | BGM, fanfare, SE; no BGS (ambient loop) channel; no BGM push/pop. |
| Movie | yes | missing | extra | |
| Scene control: battle, shop, name input, menu, save, game over, title | yes | partial | core | All except game over for a non-Pokémon game. |
| System: disable save, menu, encounters, formation; change window skin | yes | unchecked | full | |
| Map: change tileset, battleback, parallax, get location info | yes | partial | full | `setmetatile`, battle backgrounds per map. |
| Script call and plugin commands | yes | done | core | Modules register commands (`TScript.register`). |
| Cutscene timeline | no | missing | full | Camera, actors and messages on a timeline resource. |

### A3. Maps and the field

| Feature | MZ | Tessera | Priority | Notes |
|---|---|---|---|---|
| Grid movement, run, collisions, elevation | yes | done | core | |
| Seamless map connections | no | done | core | `TMapNeighbors`, `TMapStream`. |
| Map loop (horizontal/vertical) | yes | missing | extra | |
| Parallax background on a map | yes | missing | extra | The owner removed parallax from screens; maps not decided. |
| Vehicles (boat, ship, airship) | yes | missing | full | Surf exists in the Pokémon module; Bicycle missing. |
| Followers (party walking behind) | yes | done | full | `TFollowers`. |
| Weather, day light, map name popup | partial | done | full | `TWeather`, `TDayTime`, `TPlaceName`. |
| Encounters by region/map | yes | done | core | Pokémon module only (A4 for the generic one). |
| Mouse and touch movement | yes | partial | core | Touch pad; mouse on menus; click-to-walk not checked. |

### A4. Database and the generic battle

A game that is not about Pokémon has none of this yet: every battle is the Pokémon module's.

| Feature | MZ | Tessera | Priority | Notes |
|---|---|---|---|---|
| Actors (name, class, level, face, battler, equipment) | yes | missing | core | |
| Classes (exp curve, stat curves, skills learnt) | yes | missing | core | |
| Skills (cost, scope, damage formula, effects) | yes | missing | core | |
| Items, weapons, armours | yes | partial | core | `TItem` with pockets and field effects; no weapons, armours or equipment slots. |
| Enemies and troops (with battle event pages) | yes | missing | core | |
| States (poison, sleep... with traits and removal) | yes | missing | core | |
| Traits and effects (the shared rule system) | yes | missing | core | |
| Animations (effects on battlers) | yes | missing | full | The Pokémon module has its own (`TBw2MoveAnimation`). |
| Types, terms, system (start party, vehicles, sounds) | yes | missing | core | |
| Battle: front view and side view | yes | missing | core | |
| Battle: turn and time progress (TPB) | yes | missing | full | |
| Battle AI (action patterns with conditions) | yes | missing | core | |
| Escape, rewards, level up, game over | yes | missing | core | Pokémon module has its own. |

### A5. Menus

| Feature | MZ | Tessera | Priority | Notes |
|---|---|---|---|---|
| Main menu | yes | done | core | `TStartMenu`, entries registered by modules. |
| Item | yes | done | core | `TBagScreen`. |
| Skill, Equip, Status (generic) | yes | missing | core | Pokémon summary only. |
| Formation | yes | done | core | Party screen (Pokémon module). |
| Options (volumes, always dash, command memory) | yes | done | core | `TOptionsScreen`. |
| Save, load, autosave | yes | partial | core | Save screen and slots; no autosave (MZ has it; also on app pause on mobile). |
| Game end | yes | unchecked | core | |
| Shop | yes | done | core | Pokémon Mart (`TBw2Shop`); no generic shop with equipment. |
| Name input | yes | done | core | `TNameInputScreen`. |
| Title, new game, continue | yes | done | core | `TTitleScreen`, `TTitleMenu`. |
| Every screen a customizable scene | no | done | core | Tessera's own rule (`docs/work/UI.md`). |

### A6. Beyond RPG Maker

| Feature | Tessera | Notes |
|---|---|---|
| Multiplayer (LAN, internet rooms, ghosts, host authority) | done | `TesseraNetwork`, WebRTC rooms. |
| Making games on the phone | partial | The editor runs on Android; play-from-editor on mobile deferred. |
| Translations by CSV column | done | `TLocale`, Languages panel. |
| Debug menu in the game | done | `TDebugMenu`. |

---

## Part B. The Pokémon module (La Base de Sky / Essentials)

The folder of Sky's scripts is given for each block.

### B1. Battle (`028`–`035`)

| Feature | Sky | Tessera | Priority | Notes |
|---|---|---|---|---|
| Battle engine, all moves, abilities, items | yes | done | core | Showdown gen 9 port, 524/524 battles equal to Showdown. |
| Singles, doubles | yes | done | core | |
| Triples, rotations | partial | missing | extra | |
| Mega Evolution, other gimmicks | yes | done | full | Mega, Dynamax effects present. |
| Capture, Poké Ball effects | yes | partial | core | `TBw2Capture`; the Pokédex it needs is missing (B4). |
| Exp, Exp. Share, level up, move learning | yes | done | core | |
| Trainer AI (move scores, switching, items, mega, skill level) | yes | missing | core | Trainers choose at random (`TShowdownRandomAI`). |
| Battle animations | yes | done | full | pokebw2's effect scripts. |
| Safari Zone | yes | missing | extra | |
| Bug-Catching Contest | yes | missing | extra | |
| Battle Palace, Battle Arena | yes | missing | extra | |
| Recorded battles and replays | yes | missing | extra | |
| Shadow Pokémon, Purify Chamber | yes | missing | extra | |

### B2. Overworld (`037`–`039`)

| Feature | Sky | Tessera | Priority | Notes |
|---|---|---|---|---|
| Wild encounters (grass, water, caves, dark grass) | yes | done | core | |
| Encounter modifiers (Repel, abilities, lead Pokémon) | yes | partial | core | Repel steps work; no offer of another when it ends; abilities not checked. |
| Field moves: Surf | yes | done | core | |
| Field moves: Cut, Rock Smash, Strength, Waterfall | yes | done | core | `FIELD_MOVES.md`; Fly, Flash, Dive missing |
| Field moves: Cut, Strength, Rock Smash, Waterfall, Dive, Flash, Headbutt | yes | missing | core | The HM pose and cut-in exist (`TBw2FieldMove`). |
| Field moves: Fly, Dig, Teleport, Sweet Scent | yes | missing | core | |
| Fishing (rods, bite, tables) | yes | partial | core | Tables imported; the rod cannot be used. |
| Berry plants | yes | missing | full | `berrytree` command registered only. |
| Day Care, eggs, hatching | yes | missing | full | `TPokemon.egg` field only. |
| Roaming Pokémon | yes | missing | full | |
| Poké Radar | yes | missing | extra | |
| Static and legendary battles | yes | partial | core | `setwildbattle`; shiny lock, own music not checked. |
| Trainers that see you, trainer battles | yes | done | core | `TBw2Trainers`, `TBw2FieldEvent` sight. |
| Trainer intro bars and transitions | yes | done | full | pokebw2's transitions. |
| Day and night, seasons | yes | done | full | `TDayTime`, `TBw2Season`. |
| Weather on the map | yes | done | full | |
| Exit arrows on doors | yes | missing | full | |
| Shadows under characters | yes | unchecked | full | |
| Random dungeons | yes | missing | extra | |
| Hidden items, item balls | yes | partial | core | `finditem` and the item pose; hidden items (found with A) not checked. |

### B3. Items (`041`)

| Feature | Sky | Tessera | Priority | Notes |
|---|---|---|---|---|
| Bag with pockets, sort, register | yes | partial | core | Pockets and sort; no registered item on a button. |
| Field use: medicine, Rare Candy, evolution stones | yes | done | core | |
| Field use: TMs/HMs | yes | unchecked | core | |
| Field use: Repel, Escape Rope, rods, bicycle | yes | partial | core | Repel only. |
| Battle items | yes | done | core | |
| Mail | yes | missing | extra | |
| Phone | yes | missing | extra | |
| Item PC storage | yes | missing | full | |

### B4. Pokémon (`043`–`046`)

| Feature | Sky | Tessera | Priority | Notes |
|---|---|---|---|---|
| Species data, forms, regional forms | yes | done | core | PokéAPI + Showdown layer. |
| Form changes by item, time, place | yes | partial | full | Megas, fusions, regional evolutions; Gracidea, Reveal Glass, Rotom, Deoxys missing. |
| PC storage boxes | yes | done | core | `TBoxScreen`; auto-sort missing. |
| Trade evolution and trading | yes | missing | full | |
| Player, trainer types, money, badges | yes | partial | core | Money, badges as data; trainer card missing. |
| Pokédex: seen/caught, regional dexes | yes | missing | core | |

### B5. Screens (`048`–`049`)

| Feature | Sky | Tessera | Priority | Notes |
|---|---|---|---|---|
| Pause menu | yes | done | core | |
| Party, summary | yes | done | core | |
| Bag | yes | done | core | |
| Pokédex (list, entry, search, area) | yes | missing | core | |
| Region map, Fly map | yes | missing | core | |
| Trainer card | yes | missing | core | |
| Pokégear / C-Gear (phone, map, jukebox, themes) | yes | missing | full | |
| Ready menu (registered items) | yes | missing | full | |
| Save, load, options | yes | done | core | |
| Poké Mart | yes | done | core | |
| BP shop | yes | missing | extra | |
| Move Relearner, Egg Move tutor | yes | missing | full | |
| Mystery Gift | yes | missing | extra | |
| Text entry (names) | yes | done | core | |
| Encounter list of the map | yes | missing | full | |
| "New species registered" | yes | missing | full | |
| Item found popup | yes | done | core | Item pose and message. |
| Evolution scene | yes | done | core | |
| Egg hatching scene | yes | missing | full | |
| Trade scene | yes | missing | full | |
| Hall of Fame | yes | missing | core | |
| End credits roll | yes | missing | core | Credits exist as data (`TCredits`), not as a screen. |
| Splash and title | yes | done | core | |

### B6. Minigames and facilities (`051`–`056`)

| Feature | Sky | Tessera | Priority | Notes |
|---|---|---|---|---|
| Slot machine, Voltorb Flip, Triple Triad, Mining, Lottery, tile puzzles, duel | yes | missing | extra | |
| Battle Frontier (Battle Tower, Battle Factory, rules and cups) | yes | missing | extra | |

### B7. Tools (`060`–`065`)

| Feature | Sky | Tessera | Priority | Notes |
|---|---|---|---|---|
| Debug menu (Pokémon, items, flags, battles) | yes | done | core | |
| Map connections editor, terrain tags | yes | done | core | In the map editor. |
| Sprite positioning (battle offsets) | yes | unchecked | full | |
| Animation editor | yes | missing | full | Animations come from pokebw2. |
| PBS-style data import/export | yes | partial | full | PokéAPI and Showdown; no PBS importer. |
| Passability debug view | yes | unchecked | full | |

---

## Suggested order

1. **A Pokémon game from start to end**: Pokédex (B4, B5), field moves with the region map and
   Fly (B2, B5), fishing, trainer AI (B1), trainer card, Hall of Fame and end credits.
2. **Make games without leaving the app**: event pages with conditions, common events, self
   switches, timer, pictures (A2); script and text editors; autotiles; game icon and desktop
   presets (A1).
3. **The rest of a full Pokémon game**: Day Care and eggs, trades, Move Relearner, berries,
   roaming Pokémon, Pokégear, ready menu, item PC.
4. **A non-Pokémon RPG**: database, generic battle and its menus (A4, A5), vehicles.
5. **Extras**: minigames, Battle Frontier, Safari, contests, Mystery Gift, recorded battles.
