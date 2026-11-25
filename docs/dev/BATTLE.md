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
  `last_request`, `end_reason` (set before `ended`: "" for a normal win, else a reason key);
  `choose(choice)`, `undo()`, `forfeit()`, `is_active()`.
- `TBattleBackend`: the simulator as the session drives it (synchronous `start` / `choose` /
  `forfeit`, signals `update`, `request`, `choice_rejected`, `ended`). `TShowdownEngine` (engine) extends it; tests use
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

## Session (`core/`)

| File | Class | Role |
|---|---|---|
| `t_battle_setup.gd` | `TBattleSetup` | Resource: `format`, `teams` / `names` per side, `seats` (`LOCAL`, `AI`, `REMOTE`), `battle_seed`, `options`; `vs_ai()`, `hot_seat()`, `random_seed()` |
| `t_battle_session.gd` | `TBattleSession` | One battle on this machine: the backend on a worker thread, seats, filtering, record |
| `t_battle_local_client.gd` | `TBattleLocalClient` | `TBattleClient` of a local seat |
| `t_battle_ai.gd`, `t_battle_random_ai.gd` | `TBattleAI`, `TBattleRandomAI` | Computer players: `choose(request) -> String` |
| `t_battle_record.gd` | `TBattleRecord` | Setup + ordered inputs + winner, end reason and the raw log; `replay(backend)` |

`TBattleSession.new(setup, backend = null)` copies the setup and fixes its seed
(`"sodium," + 32 hex digits`, Showdown's format) when it is empty, so the record always replays.
Without a backend it calls the static `TBattleSession.backend_factory` (to be set to make
`TShowdownEngine`s). `start()` starts one `Thread` per session; every backend call (`start`,
`choose`, `undo`, `forfeit`) runs on it, in the order the main thread queued them (a `Mutex`-guarded
command list and a `Semaphore`). The main thread never waits for a turn.

- **Batches**: what the backend emits during one command (events, requests, rejections, accepted
  choices, the end) is collected on the worker and handed over as one batch. `poll()` delivers
  batches on the main thread; the session connects it to `SceneTree.process_frame` while it runs, so
  games need not call it (tests and `TBattleNet` call it directly). Within a batch, events go first,
  then rejections, then requests, then the end: Showdown writes a request before the turn's log, a
  scene wants the opposite.
- **Filtering**: each non-AI seat gets `seen_by(side)` of every event (`side_events`, and its local
  client's `events_received`); `public_events` carries `seen_by("")` for spectators. Requests go to
  their seat only (`side_request` / `request_received`); requests of AI seats never leave the worker.
- **AI seats**: answered on the worker right after the backend asks, with `set_ai(side, ai)` or a
  `TBattleRandomAI` seeded with `battle_seed + side`. A rejected AI choice is retried once as
  `default` (not after `[Unavailable choice]`, which brings a new request).
- **Choices**: `choose(side, choice, rqid = -1)`. Refused at once with `REJECT_NOT_RUNNING` when the
  battle is not running and `REJECT_MALFORMED` for control characters (a line break would inject a
  second command into Showdown's stream) or more than 128 characters. With `rqid >= 0` the worker
  refuses it as `REJECT_STALE` unless it answers the side's latest request. Everything else is the
  backend's call: its `[Invalid choice] ...` message reaches the seat unchanged. Only accepted
  inputs are recorded (`>p1 move 1`, `>p2 undo`, `>forfeit p1`).
- **Waiting**: `waiting_changed(side, waiting)` and `is_waiting_for(side)` say whether a human seat
  owes a choice (true on a non-wait request, after a rejection or an undo; false once accepted).
  `TBattleNet` runs its turn timer on it.
- **Forfeit**: `forfeit(side, reason)`. If the backend has a `forfeit(side)` method it is used;
  otherwise the session writes `|message|<name> forfeited.` and `|win|<other name>` itself.
- **End**: `ended(winner, reason)` (reason `""` for a normal end, else a key below); local clients
  get `ended(winner)`. The worker leaves after the batch with the end, `poll()` joins it, drops the
  backend and the AIs, and disconnects from the frame signal.
- **Cancel**: `cancel()` returns at once even mid-turn: seats get `ended("")` with
  `REASON_CANCELLED`, nothing more is delivered, and the worker stops after the backend call it is
  in. `close()` does the same and blocks until the thread is joined. A session nobody holds joins its
  thread when freed (at most one turn).
- **Ownership**: a local client holds its session; the session holds its clients weakly
  (`client(side)` returns the live one or makes a new one), so dropping the scene's client frees
  the battle. No cycles: three battles in a row leave the object and resource counts unchanged.

`TBattleRandomAI.new(seed, move_chance = 0.9, mechanics_chance = 0.0)` follows Showdown's random
player: a usable move (with a foe target in doubles, `-ally` for `adjacentAlly`), sometimes a switch
when not trapped, `pass` for fainted or commanding slots, distinct replacements on forced switches
(fainted members for Revival Blessing), a shuffled `team` order at team preview, at most one
mechanic (Tera, Mega, Dynamax) per turn. Same seed and requests, same choices.

Translation keys used (not yet in a CSV; see below): `BATTLE_END_FORFEIT`, `BATTLE_END_CANCELLED`,
`BATTLE_REJECT_STALE`, `BATTLE_REJECT_MALFORMED`, `BATTLE_REJECT_NOT_RUNNING`.

## Network (`net/`)

`TBattleNet.new(session: TNetSession, channel = 40)` on every peer (`CHANNEL` =
`CHANNEL_CUSTOM_START + 8`); call `poll()` every tick after `TNetSession.poll()`, `dispose()` at the
end. The same object is the player side on every peer and the authority on the host. A
non-dedicated host plays through the same code: its own packets go through in-memory inboxes
instead of the network, so it is filtered exactly like a client.

Flow:

1. `challenge(peer, format, team) -> id` sends the challenger's team to the host only. The host
   checks the target (a player, not oneself), the format, the team (not empty, at most
   `max_team_bytes`, 8 KiB) and that nobody is in a battle, then sends the target `challenged(from,
   id, format)`. `accept(from, id, team)`, `decline(from, id)`, `cancel_challenge(id)`; refusals and
   endings arrive as `challenge_closed(peer, id, reason)` with `BATTLE_CHALLENGE_DECLINED`,
   `_CANCELLED`, `_BUSY`, `_GONE`, `_INVALID`. Starting a battle closes every other challenge of both
   players as busy.
2. On accept the host builds the `TBattleSetup` (challenger p1, names from the session, both seats
   `REMOTE`, seed from the host), makes a backend with `backend_factory` (else
   `TBattleSession.backend_factory`) and starts a `TBattleSession`. Both players get
   `battle_started(client: TBattleNetClient)` (`side`, `format`, `battle_id`, `opponent_peer`).
   Connect to the client inside that signal: the first events can follow in the same poll.
3. The host sends each player its `side_events` and its own `side_request` (`request.raw` as JSON;
   the client rebuilds it with `TBattleRequest.from_dict`). Choices carry the request's `rqid`;
   stale ones come back as `choice_rejected(REJECT_STALE)`, illegal ones with the simulator's
   message. Packets from a peer that is not a player of that battle are ignored.
4. A player who leaves (or times out at the session level) forfeits with `BATTLE_END_OPPONENT_LEFT`.
   A player with a pending choice for more than `choice_timeout_ticks` (default 7200, two minutes;
   0 disables) forfeits with `BATTLE_END_TIMEOUT`. When the host's session ends, every battle is
   cancelled and every client ends with `BATTLE_END_HOST_LEFT`. Clients read
   `TBattleNetClient.end_reason`.
5. Spectators: `spectate(player_peer)` gives a client with `side == ""` that receives the public log
   from the start (the host keeps it) and the public events after; `stop_spectating(client)`.

Messages (channel byte, message byte, little-endian; `blob` = `u8 flags` + the rest of the packet,
deflated when it saves bytes and the text has 160 bytes or more):

| Message | Direction | Layout | Measured |
|---|---|---|---|
| `MSG_CHALLENGE` (1) | player → host | `u32 target, u16 id, u8 format, blob team` | 228 (3-member test team, 389 bytes of text) |
| `MSG_ACCEPT` (2) | player → host | `u32 challenger, u16 id, blob team` | 206 |
| `MSG_DECLINE` (3) | player → host | `u32 challenger, u16 id` | 8 |
| `MSG_CANCEL` (4) | player → host | `u16 id` | 4 |
| `MSG_CHOICE` (5) | player → host | `u16 battle, u32 rqid, str8 choice` | 17 ("move 1 1") |
| `MSG_UNDO` (6) | player → host | `u16 battle, u32 rqid` | 8 |
| `MSG_FORFEIT` (7) | player → host | `u16 battle` | 4 |
| `MSG_SPECTATE` (8) / `MSG_STOP_SPECTATING` (9) | player → host | `u32 player` / `u16 battle` | 6 / 4 |
| `MSG_CHALLENGED` (20) | host → player | `u32 challenger, u16 id, u8 format` | 9 |
| `MSG_CHALLENGE_CLOSED` (21) | host → player | `u32 challenger, u16 id, u32 target, u8 reason` | 13 |
| `MSG_BATTLE_START` (22) | host → player | `u16 battle, u8 format, u8 side (255 spectator), u32 opponent, u32 challenger, u16 id` | 16 |
| `MSG_EVENTS` (23) | host → player | `u16 battle, blob lines joined by \n` | up to 159 per batch (scripted) |
| `MSG_REQUEST` (24) | host → player | `u16 battle, blob request JSON` | 457 (1,345 bytes of JSON) |
| `MSG_REJECTED` (25) | host → player | `u16 battle, blob message` | |
| `MSG_END` (26) | host → player | `u16 battle, u8 reason, str8 winner` | 9 + name |

A whole scripted singles battle (3 against 3) costs a player about 8.7 KB received. Sizes with the
real engine will be larger per turn (more lines, 6-member requests) and should be measured again at
integration.

What never travels: the opponent's team text, its requests, the private versions of its `|split|`
lines and the host's raw log. `test_battle_net` checks it byte by byte on what each peer's
`SceneMultiplayer` received (raw bytes and inflated blobs), for clients and for the host's own seat.

Reason and rejection keys (`BATTLE_END_*`, `BATTLE_CHALLENGE_*`, `BATTLE_REJECT_*`) travel as
numeric codes or are produced on the receiving peer; they still need rows in a translation CSV
(a `battle.csv` for the `BATTLE_` prefix, registered like `runtime.csv`). Showdown's own
`[Invalid choice]` messages are English and pass through unchanged.

## Tests (session and network)

- `tests/battle/lib/t_scripted_battle_backend.gd` (`TScriptedBattleBackend`): a deterministic
  stand-in for the simulator speaking Showdown's protocol: `|split|` pairs with exact HP for the
  owner and percent for others, Showdown-shaped requests (moves with targets, forced switches,
  waits, team preview, rqids), Showdown's error texts, undo, a winner, requests emitted before the
  update; it counts calls made on the main thread and can sleep per turn.
  `t_battle_fixtures.gd` (teams and the strings that must never leak), `t_battle_test_seat.gd`
  (a recording player that answers with `TBattleRandomAI`).
- `tests/battle/test_battle_session.gd`: vs AI, hot-seat, AI vs AI with replay (same log from setup +
  inputs; same seed gives the same AI choices), doubles, team preview, illegal / malformed / stale
  choices, undo, close, forfeit (synthesized and through the backend), cancel mid-turn (returns in
  well under 20 ms, frames keep flowing while the turn finishes, nothing delivered after), a session
  dropped mid-battle, and object / resource / orphan counts after three battles.
- `tests/battle/test_battle_net.gd`: over `TNetLoopback` with 3 ticks of latency and 3 of jitter:
  challenge, decline, cancel, invalid and gone; two clients through a dedicated host; the host
  playing; doubles; illegal, malformed and stale choices and a forged forfeit from outside the
  battle; a player leaving; the turn timeout; the host leaving; a spectator; message sizes (printed).

Run with `tests/run.sh test_battle_session test_battle_net`.

## Real simulator

`TBattleSession` builds a `TShowdownEngine` when no backend or `backend_factory` is given, and
`TShowdownRandomAI` is a `TBattleAI`. The engine's static Dex and JS caches are shared by the
process, so a process-wide lock lets one battle simulate at a time (sessions on several threads
take turns); `auto_release` frees the Dex caches when the last open battle closes
(`TShowdownEngine.open_battles()`). `winner` is the player's name, as in Showdown's `|win|` line,
and `winner_side` its side id. `tests/battle/test_battle_real.gd` plays AI against AI in singles and
doubles (about 1.7 s and 3.5 s per battle, the main thread never above 8 ms per frame), a player
seat answering its requests, an exact replay of the record (timestamps aside) and checks that the
caches are released and nothing leaks.
