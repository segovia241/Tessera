# Modules

Status: planned. Nothing of the B2W2 port is integrated yet. This document fixes the separation every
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
  exports. This is checked by a test (`tests/test_modules_isolation.gd`, to be written with the first
  `pokebw2` integration) that scans `rpg` sources for references to `pokebw2`.

Why this direction: the RPG maker must be useful without Pokémon, and the port reuses the movement,
collision, map and network code instead of duplicating it. A shared third module is not needed while
`rpg` exposes extension points.

## Folder layout

| `rpg` | `pokebw2` |
|---|---|
| `addons/tessera_runtime/` | `addons/tessera_pokebw2/` (game runtime: battle, party, data, behaviors) |
| `app/` | `app/modules/pokebw2/` (editor panels, importers, project template additions) |
| `templates/game_base/` | `templates/pokebw2/` (files added on top of `game_base`) |
| `tests/test_*.gd` | `tests/pokebw2/test_*.gd` |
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
  project template overlay and export filters. The app shows a module only when it is installed and
  enabled.
- **Network message channels**: modules register their own message types (trades, battles) on the
  session without changing the step sync protocol.

## Enabling, disabling, removing

- Per game project: the module is enabled when its addon is present and enabled in
  `project.godot` (`editor_plugins/enabled`) and listed in `tessera/modules` project setting. Disabled
  means its autoloads, menus and editor tabs are not registered.
- In the app: `app/modules/pokebw2/` can be deleted, or turned off in Settings; the app then hides
  every `pokebw2` UI and creates projects from `game_base` only.
- New projects get `pokebw2` only when the user chooses the Pokémon template.
- Removing it from an existing project: delete `addons/tessera_pokebw2/` and the module's data
  folders; maps keep working because `rpg` treats unknown behavior ids as normal tiles.

## Exports

- Exports of a project that does not enable `pokebw2` contain none of its files: the module lives in
  its own folders, and the export preset's `exclude_filter` lists them when the module is disabled.
- Builds of the Tessera app itself are produced with and without the module (two export presets),
  so a public build can ship without any B2W2 content.
- B2W2 assets are extracted from the user's own data, never committed to `rpg` folders and never
  included in a build that does not enable the module.
