# Modules

Status: started. Only `TBw2MapProperties` and the isolation test (`tests/app/test_modules_isolation.gd`) exist. This document fixes the separation every
future change must respect.

Tessera is split into two modules:

| Module | Contents | Required |
|---|---|---|
| `rpg` | Generic grid RPG: core movement and collision, maps, actors, NPCs, events, networking, UI, app, project templates | always |
| `pokebw2` | The Pokémon Black 2 / White 2 port: battle, party, Pokémon data, B2W2 behaviors (surf, ledges with B2W2 effects, encounters), B2W2 assets and editors | optional |

## Dependency direction

`pokebw2` depends on `rpg`. `rpg` never depends on `pokebw2`.

- No file under `addons/tessera_runtime/`, `addons/tessera_ui/`, `app/` (outside `app/modules/`) or
  `templates/game_base/` may reference a `pokebw2` class, path, constant or asset.
- `pokebw2` extends `rpg` only through the extension points below.
- Removing every `pokebw2` folder must leave a project that builds, runs, passes the `rpg` tests and
  exports. This is checked by `tests/app/test_modules_isolation.gd`, which scans `rpg` sources for
  references to `pokebw2`.

Why this direction: the RPG maker must be useful without Pokémon, and the port reuses the movement,
collision, map and network code instead of duplicating it. A shared third module is not needed while
`rpg` exposes extension points.

## Folder layout

| `rpg` | `pokebw2` |
|---|---|
| `addons/tessera_runtime/` | `addons/tessera_pokebw2/` (game runtime: `battle/` with the Showdown simulator, sessions, network battles and the battle scene (see `pokebw2/BATTLE.md`), party, data, behaviors; `i18n/pokebw2.csv` for its texts) |
| `app/` | `app/modules/pokebw2/` (editor panels, importers, project template additions) |
| `templates/game_base/` | `templates/pokebw2/` (files added on top of `game_base`) |
| `tests/<area>/test_*.gd` | `tests/pokebw2/test_*.gd`, `tests/pokebw2/battle/` |
| `tools/` | `tools/pokebw2/` (Showdown import, benchmark) |
| `docs/user/`, `docs/dev/` | `docs/user/pokebw2/`, `docs/dev/pokebw2/` |

## Extension points `rpg` provides

- **Behavior registry**: tile behaviors are registered by id and name, not a closed enum. `pokebw2`
  registers its own (tall grass encounters, surf water, B2W2 special tiles).
- **Collision special results**: the player controller asks registered handlers what to do with a
  collision result (ledge jump is built in; stop surfing, rock smash and similar come from modules).
- **Actor components**: extra per-actor data and per-tick hooks without subclassing `TActor`.
- **Field hooks**: signals on step finished, tile entered, interaction, so encounters and trainer
  sight live in `pokebw2`.
- **App module registry**: `app/modules/` entries declare id, name, editor tabs, inspector panels,
  project template overlay and export filters. The app shows a module only when its folder is in the
  build.
- **Followers**: `TFollowers.register_source(id, source)` adds followers after the companion
  (`pokebw2` adds the party's Pokémon, `docs/dev/FOLLOWERS.md`).
- **Network message channels**: modules register their own message types (trades, battles) on the
  session without changing the step sync protocol.

## Enabling, disabling, removing

The module is a build-time choice, never a runtime switch. An exported build either contains
`pokebw2` or does not; there is no toggle inside an exported app or game.

- Own RPG: build without `pokebw2` and nothing else changes.
- Pokémon fangame: build with `pokebw2`.
- In the Tessera app: the module registry discovers the modules whose folders are in the build. A
  build without `app/modules/pokebw2/` shows no trace of it. There is no Settings toggle.
- In a game project: the choice is made when the project is created (generic template or Pokémon
  template) and can be changed while editing, before exporting, by adding or removing
  `addons/tessera_pokebw2/` and its data folders; maps keep working because `rpg` treats unknown
  behavior ids as normal tiles.

## Exports

- A build without the module contains none of its files: the module lives in its own folders, and
  the preset's `exclude_filter` lists them.
- The Tessera app has two export presets: `Tessera RPG` (excludes every `pokebw2` folder) and
  `Tessera RPG + pokebw2`. The same split applies to game projects created with the Pokémon template.
- Tessera ships no ROM extractor and no Nintendo assets. Game makers bring their own art and data
  through the generic importers; module data is never committed to `rpg` folders and never included
  in a build that does not enable the module.

## Map properties

- One properties .tres per map, assigned to `TesseraMap.properties`.
- `rpg` defines `TMapProperties`. A module adds fields by extending it: `pokebw2` has
  `TBw2MapProperties extends TMapProperties` (`addons/tessera_pokebw2/maps/`), and Pokémon
  projects save their map properties with that class. The module reads its fields with
  `TBw2MapProperties.of(map)` (null for a plain `TMapProperties`).
- Split, following porymap and the BW2 zone header: name, show name, kind, floor, music, weather,
  dark, running, connections and custom values are `rpg`; seasonal music, bike/surf music,
  cycling, Escape Rope, Fly (from, landing), encounter table, battle background and dive/emerge
  maps are `pokebw2`. From NoomEngine: place icon, place display, banner scene, weather fade,
  screen effects, followers and sound effects are `rpg`; party followers, evolution marks, Dynamax
  zone, wild encounters, battle environment, seasonal, season encounter tables and season textures
  are `pokebw2` (`docs/dev/MAP_PROPERTIES.md`).
- The place name banner is `rpg` (`TPlaceName`, a plain banner); `pokebw2` registers the B2W2
  banner for the screen id `place_name`. Seasons and the season banner are `pokebw2`
  (`TBw2Season`), hooked on `TMapTravel.events().map_entered` (`docs/dev/PLACE_NAME.md`).
- Music goes through `TMapProperties.resolve_music()`; subclasses override it (seasons).
- `tests/fixtures/pokebw2_maps/maps/bw2_demo_map_properties.tres` replaces the generic one in Pokémon projects.
- Removing the module from a Pokémon project: map files saved as `TBw2MapProperties` no longer
  load (the map falls back to default properties and logs an error). Switch their script to
  `t_map_properties.gd` in the inspector first; the generic fields keep their values.

## Saves

- A module stores its progress in its own `TSaveSection`s, registered with
  `TSave.register_section` when the module starts; ids start with the module name
  (`pokebw2.party`, `pokebw2.bag`, `pokebw2.pokedex`).
- `rpg` never reads module sections. A save made with the module loads in a build without it:
  the module sections are kept untouched and written back, and the module reads them again when it
  is back. Details: `docs/dev/SAVE.md`.
