# Battle system

Pokémon Showdown's simulator (transpiled to GDScript by NoomEngine, see `BATTLE_PORT.md`) behind a
Tessera API that works the same for a battle against the computer, between two players on one
machine or between players over the network, and a battle scene that only reads what its side may
see. Everything follows Tessera's code rules: English, explicit types (never `:=`), no comments
except `##` documentation, visible text through translation keys.

## Folders and owners

| Folder | What | Owner |
|---|---|---|
| `addons/tessera_battle/showdown/` | The simulator: JS runtime, Showdown's battle code, the Dex (scripts, `.tres`, index) and `TShowdownEngine`, the adapter that turns its streams into `TBattleEvent` / `TBattleRequest` | engine |
| `tools/battle/` | `import_showdown_export.gd`: converts NoomEngine's `export/combate` into `showdown/` (types, comments, paths, index). Generated parts are only changed through this tool | engine |
| `addons/tessera_battle/core/` | `TBattleEvent`, `TBattleRequest`, `TBattleClient` (contract, below), `TBattleSetup`, `TBattleSession` (one battle on a worker thread), AI, local clients | session |
| `addons/tessera_battle/net/` | Battles over `TNetSession`: the host runs the simulation, clients send choices and receive only what their side may see | session |
| `addons/tessera_battle/scene/` | The battle scene and its parts as real nodes in `.tscn` files, and the presenter that plays events | scene |
| `tests/battle/` | Tests of each part (`TTest`, run with `tests/run.sh`) | each its own |

## Contract (fixed, in `core/`)

- `TBattleEvent`: one protocol line split into `type`, `args`, `actor`, `from`, `of`, `tags`;
  `private_side` / `public_event` for `|split|` lines; `seen_by(side)`.
- `TBattleRequest`: a side's request, typed (`kind` MOVE, SWITCH, TEAM_PREVIEW, WAIT; `active[]` with
  moves and mechanics; `force_switch[]`; `team[]`; `raw`).
- `TBattleClient`: a seat. Signals `events_received(events)`, `request_received(request)`,
  `choice_rejected(message)`, `ended(winner)`, always on the main thread; `side`, `format`,
  `last_request`; `choose(choice)`, `undo()`, `forfeit()`, `is_active()`.

- `TBattleBackend`: the simulator as the session drives it (synchronous `start` / `choose`, signals
  `update`, `request`, `choice_rejected`, `ended`). `TShowdownEngine` (engine) extends it; tests use
  scripted ones.

The scene depends only on the first three; the session on the four. The session provides the clients: local (a session on this
machine, the other seats being AI or other local clients) and network (a seat whose battle runs on
the host).

## Rules

- **Authority**: one simulation per battle. Offline it runs on this machine; online it runs on the
  host. Clients never simulate, so they cannot desync or cheat; they send choices and receive
  events already filtered for their side (`seen_by`), and their own request only.
- **Threads**: a turn costs 50-250 ms, so the simulation never runs on the main thread.
- **Determinism**: a battle is its setup (format, teams, seed, options) plus the ordered choices;
  that is enough to replay it or check it against Showdown.
- **Memory**: when no battle runs, the Dex caches are released, so RAM goes back to its level
  before the battle and nothing is left at exit.
- **Scenes without `@tool`**: every visible part of the battle (backdrop, platforms, Pokémon slots,
  HP boxes, message box, menus) is a node saved in a `.tscn` with sample content, so it shows and
  can be moved, restyled or replaced in the editor without running code. Scripts only drive those
  nodes at run time; they never create the layout. Look and data go in Resources and themes.
