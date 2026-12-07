# Battle system

Pokémon Showdown's simulator (transpiled to GDScript by NoomEngine, see `BATTLE_PORT.md`) behind a
Tessera API that works the same for a battle against the computer, between two players on one
machine or between players over the network, and a battle scene that only reads what its side may
see. Everything follows Tessera's code rules: English, explicit types (never `:=`), no comments
except `##` documentation, visible text through translation keys.

## Folders and owners

| Folder | What | Owner |
|---|---|---|
| `addons/tessera_pokebw2/battle/showdown/` | The simulator: JS runtime, Showdown's battle code, the Dex (scripts, `.tres`, index) and `TShowdownEngine`, the adapter that turns its streams into `TBattleEvent` / `TBattleRequest` | engine |
| `tools/pokebw2/battle/` | `build_battle_camera.gd`: B2W2 camera tracks and shots from `../pokebw2` (`BATTLE_CAMERA.md`). `import_showdown_export.gd`: converts NoomEngine's `export/combate` into `showdown/` (types, comments, paths, index). Generated parts are only changed through this tool | engine |
| `addons/tessera_pokebw2/battle/core/` | `TBattleEvent`, `TBattleRequest`, `TBattleClient` (contract, below), `TBattleSetup`, `TBattleSession` (one battle on a worker thread), AI, local clients | session |
| `addons/tessera_pokebw2/battle/net/` | Battles over `TNetSession`: the host runs the simulation, clients send choices and receive only what their side may see | session |
| `addons/tessera_pokebw2/battle/scene/` | The battle scene and its parts as real nodes in `.tscn` files, and the presenter that plays events | scene |
| `tests/pokebw2/battle/` | Tests of each part (`TTest`, run with `tests/run.sh`) | each its own |

## Contract (fixed, in `core/`)

- `TBattleEvent`: one protocol line split into `type`, `args`, `actor`, `from`, `of`, `tags`;
  `private_side` / `public_event` for `|split|` lines; `seen_by(side)`.
- `TBattleRequest`: a side's request, typed (`kind` MOVE, SWITCH, TEAM_PREVIEW, WAIT; `active[]` with
  moves and mechanics; `force_switch[]`; `team[]`; `raw`). For a partner seat it is already reduced
  to that seat: `slots` (active slots it chooses for in this request; empty = all), `partner_slots`
  (the ones its partner still chooses), `owns(slot)`, `TeamMember.partner` (the partner's members,
  with ident, details, condition and active only, never switch targets). They come from the JSON
  keys `slots`, `partnerSlots` and `side.pokemon[i].partner`, so they survive the network.
- `TBattleClient`: a seat. Signals `events_received(events)`, `request_received(request)`,
  `choice_rejected(message)`, `ended(winner)`, always on the main thread; `side`, `seat`, `slots`,
  `format`, `last_request`, `end_reason` (set before `ended`: "" for a normal win, else a reason key);
  `choose(choice)`, `undo()`, `forfeit()`, `is_active()`, `is_partner()`. A seat is a whole side
  (`seat == side`, `slots` empty) or one partner of a shared doubles side (`seat` "p1a" / "p1b",
  `side` "p1", `slots` the slot it starts with).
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
| `t_battle_setup.gd` | `TBattleSetup` | Resource: `format`, `teams` per side, `names` / `seats` (`LOCAL`, `AI`, `REMOTE`) per seat, `battle_seed`, `options`, `partner_teams` / `partner_team_size`; `vs_ai()`, `hot_seat()`, `team_vs_ai()`, `random_seed()`, `seat_ids()` |
| `t_battle_partners.gd` | `TBattlePartners` | Worker-side state of a side shared by two partners: ownership, reduced requests, validation and merging of their choices |
| `t_battle_session.gd` | `TBattleSession` | One battle on this machine: the backend on a worker thread, seats, filtering, record |
| `t_battle_local_client.gd` | `TBattleLocalClient` | `TBattleClient` of a local seat |
| `t_battle_ai.gd`, `t_battle_random_ai.gd` | `TBattleAI`, `TBattleRandomAI` | Computer players: `choose(request) -> String` |
| `t_battle_record.gd` | `TBattleRecord` | Setup + ordered inputs + winner, end reason and the raw log; `replay(backend)` |

`TBattleSession.new(setup, backend = null)` copies the setup and fixes its seed
(`"sodium," + 32 hex digits`, Showdown's format) when it is empty, so the record always replays.
Without a backend it calls the static `TBattleSession.backend_factory` (to be set to make
`TShowdownEngine`s). `start()` starts one `Thread` per session; every backend call (`start`,
`choose`, `undo`, `forfeit`) runs on it, in the order the main thread queued them (a `Mutex`-guarded
command list and a `Semaphore`). The main thread never waits for a turn. If the game closes during a
battle (the root's `tree_exiting`), the session cancels it, waits for the worker and closes the
backend: the battle screen keeps the session in a static, which Godot frees only after its threads.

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

### Partners (two players against the computer)

`TBattleSetup.team_vs_ai(team_a, team_b, ai_team, name_a, name_b, ai_name)` makes a doubles battle
whose p1 is shared by two seats, "p1a" and "p1b", each with its own team (`partner_teams`, at most
`partner_team_size` = 3 members each), and p2 an AI seat. Showdown sees one side: its team is
built by `merge_partner_teams()` as a's first member, b's first member (the two leads, with or
without team preview), then a's other members, then b's. The side's name defaults to "Ann & Bea"
(also the winner string). Seats replace sides everywhere: `client(seat)`, `choose(seat, ...)`,
`undo(seat)`, `forfeit(seat)`, `is_waiting_for(seat)`, `last_request(seat)`, `set_ai(seat, ai)` and
the `side_*` / `waiting_changed` signals carry the seat id. A side with partners has no "p1" seat.
1v1 setups are unchanged (`seat_ids()` is `["p1", "p2"]`).

- **Ownership**: every Pokémon belongs to the partner who brought it; `TBattlePartners` follows it
  through Showdown's position swaps by ident (the switches of each accepted choice, the team
  preview order, then matching each new request's idents). A slot is played by the owner of the
  Pokémon in it. Forced switch: the owner of the Pokémon that left the slot chooses when it still
  has a healthy benched member; otherwise the other partner fills the slot (Showdown does not let a
  slot stay empty while the side can fill it) and owns it from then on. Team preview: each partner
  picks one lead among its own. Limitation: two Pokémon with the same name on the shared side can
  be confused when one directly replaces the other outside a choice (Roar, Dragon Tail).
- **Requests**: each partner gets the side's request reduced to it (same `rqid`): `slots`, the
  partner's slots blanked (`active[i] = {}`, `forceSwitch[i] = false`), the partner's members
  without their set. A partner that owes nothing (only the other must switch) gets a WAIT with
  `partnerSlots`, so the scene shows "waiting for your partner".
- **Choices**: a partner sends every slot ("pass, move 1 2") or only its own slots in order
  ("move 1 2"); team preview `team N...` with its own positions; positions are always Showdown's
  in the side's team. Refused at once: a non-pass part for a slot it does not own or a whole-side
  choice (`REJECT_NOT_YOUR_SLOT`), switching in the partner's Pokémon (`REJECT_NOT_YOUR_POKEMON`),
  the wrong number of parts (`REJECT_MALFORMED`), a mechanic (Tera, Mega, Z-Move, Dynamax) its
  partner already chose this turn, since Showdown allows one per side (`REJECT_MECHANIC_TAKEN`). An accepted part only clears that seat's
  waiting flag; once every seat that owes a choice has chosen, the merged choice
  (`>p1 move 1 1, switch 5`, `>p1 team 2134`) goes to Showdown and to the record, so replay needs
  nothing new. When Showdown refuses the merged choice, every contributing partner gets its
  message and both choose again.
- **Undo**: before the merge it only drops that partner's part (nothing recorded); after it,
  `>p1 undo` reaches Showdown and the other partner's part is kept.
- **Events**: both partners get `seen_by(side)`: exact HP of the whole side (they are allies), only
  percentages of the AI's. **Forfeit** by a partner forfeits the side.
- **Computer stand-ins**: `hand_to_ai(seat, ai = null)` gives the seat to the computer for the rest
  of the battle (no more events, requests or waiting for it; used when a partner leaves);
  `choose_for(seat)` answers its pending request once (used on a partner timeout).
- **Hot-seat**: one `TBattleLocalClient` per partner (`client("p1a")`, `client("p1b")`), both bound
  to one battle scene with `TBattleScene.bind_partners(a, b)` (or each to its own scene with `bind`).
- **Partner waiting**: `TBattleClient.partner_waiting` and `partner_waiting_changed(waiting)` say
  whether the seat's partner still owes a choice; local clients get it from the session's waiting
  state, network clients from `MSG_PARTNER_WAITING`. The scene shows "waiting for your partner"
  only while it is true, else the usual waiting text.
- **Team win**: Showdown's player name of a shared side stays "Nate & Rosa"; a scene bound to a
  partner seat shows its side's win as `BATTLE_MSG_WIN_TEAM` (plural verb) with the names joined by
  `BATTLE_TEAM_NAMES` ("Nate y Rosa"), via `TBattlePresenter.team_sides` / `team_name()`.

`TBattleRandomAI.new(seed, move_chance = 0.9, mechanics_chance = 0.0)` follows Showdown's random
player: a usable move (with a foe target in doubles, `-ally` for `adjacentAlly`), sometimes a switch
when not trapped, `pass` for fainted or commanding slots, distinct replacements on forced switches
(fainted members for Revival Blessing), a shuffled `team` order at team preview, at most one
mechanic (Tera, Mega, Dynamax) per turn. Same seed and requests, same choices.

For a partner seat it only chooses for the request's `slots` and never picks partner members.

Translation keys used: `BATTLE_END_FORFEIT`, `BATTLE_END_CANCELLED`, `BATTLE_REJECT_STALE`,
`BATTLE_REJECT_MALFORMED`, `BATTLE_REJECT_NOT_RUNNING`, `BATTLE_REJECT_NOT_YOUR_SLOT`,
`BATTLE_REJECT_NOT_YOUR_POKEMON`, `BATTLE_REJECT_MECHANIC_TAKEN`.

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

6. Team battles (two players against the computer, `TBattleSetup.team_vs_ai`): `invite_partner(peer,
   team) -> id` sends the inviter's team to the host only; the target gets `partner_invited(inviter,
   id)` and answers with `accept_partner(inviter, id, team)` or `decline_partner(inviter, id)`; the
   inviter may `cancel_partner(id)`. Refusals and endings arrive as `challenge_closed` with the same
   reasons as challenges (`_INVALID` also when the host has no `partner_ai_team` or a team has more
   than `partner_team_size` members, `_BUSY` when either player is in a battle). `accept` and
   `accept_partner` only answer their own kind of invitation. On accept the host builds the setup
   (inviter "p1a", invited "p1b", both `REMOTE`, p2 the computer with `partner_ai_team` /
   `partner_ai_name`, made by `partner_ai_factory` or a `TBattleRandomAI`; seed from the host) and
   runs it like any battle; the computer always plays on the host. Each partner gets
   `battle_started` with a `TBattleNetClient` whose `seat` is "p1a" / "p1b", `slots` its starting
   slot, `partner_peer` the other player and `opponent_peer` 0. It works the same when the host is
   one of the partners (inviter or invited) and with a dedicated host. Each partner receives the
   side's events (`seen_by("p1")`: exact HP of both partners' Pokémon, percentages of the
   computer's) and only its own reduced request; rejections (`BATTLE_REJECT_NOT_YOUR_SLOT`,
   `_NOT_YOUR_POKEMON`, stale, malformed, Showdown's) go to the partner who chose. The seat is taken
   from the sending peer, so a partner cannot choose as the other.
   - **A partner leaves**: the computer takes that partner's seat for the rest of the battle
     (`TBattleSession.hand_to_ai`); the other partner gets `TBattleNetClient.partner_left`
     (`partner_peer` becomes 0; the scene shows `BATTLE_PARTNER_LEFT`) and keeps playing its own
     Pokémon to a normal end. The one who left ends with `BATTLE_END_HOST_LEFT` on its own peer, as
     in a 1v1 battle. If both partners are gone the host cancels the battle.
   - **Timeout**: a partner who does not answer within `choice_timeout_ticks` has that one request
     answered by the computer (`choose_for`); nobody forfeits.
   - **Forfeit**: a partner's forfeit gives up the whole side (the battle ends for both).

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
| `MSG_INVITE` (10) | player → host | `u32 target, u16 id, blob team` | like `MSG_CHALLENGE` less one byte |
| `MSG_CHALLENGED` (20) | host → player | `u32 challenger, u16 id, u8 format` | 9 |
| `MSG_CHALLENGE_CLOSED` (21) | host → player | `u32 challenger, u16 id, u32 target, u8 reason` | 13 |
| `MSG_BATTLE_START` (22) | host → player | `u16 battle, u8 format, u8 side (255 spectator), u32 opponent, u32 challenger, u16 id`; in team battles also `u8 slot, u32 partner` | 16; 21 in team battles |
| `MSG_EVENTS` (23) | host → player | `u16 battle, blob lines joined by \n` | up to 159 per batch (scripted) |
| `MSG_REQUEST` (24) | host → player | `u16 battle, blob request JSON` | 457 (1,345 bytes of JSON) |
| `MSG_REJECTED` (25) | host → player | `u16 battle, blob message` | |
| `MSG_END` (26) | host → player | `u16 battle, u8 reason, str8 winner` | 9 + name |
| `MSG_INVITED` (27) | host → player | `u32 inviter, u16 id` | 8 |
| `MSG_PARTNER_LEFT` (28) | host → player | `u16 battle` | 4 |
| `MSG_PARTNER_WAITING` (29) | host → partner | `u16 battle, u8 waiting`: the other partner started (1) or stopped (0) owing a choice | 5 |

A whole scripted singles battle (3 against 3) costs a player about 8.7 KB received. Sizes with the
real engine will be larger per turn (more lines, 6-member requests) and should be measured again at
integration.

What never travels: the opponent's team text, its requests, the private versions of its `|split|`
lines and the host's raw log; in team battles also the partner's team text, its requests (moves,
items, abilities, stats) and the computer's team and requests. `test_battle_net` checks it byte by byte on what each peer's
`SceneMultiplayer` received (raw bytes and inflated blobs), for clients and for the host's own seat.

Reason and rejection keys (`BATTLE_END_*`, `BATTLE_CHALLENGE_*`, `BATTLE_REJECT_*`) travel as
numeric codes or are produced on the receiving peer; their rows are in the module's
`addons/tessera_pokebw2/i18n/pokebw2.csv`. Showdown's own
`[Invalid choice]` messages are English and pass through unchanged.

## Tests (session and network)

- `tests/pokebw2/battle/lib/t_scripted_battle_backend.gd` (`TScriptedBattleBackend`): a deterministic
  stand-in for the simulator speaking Showdown's protocol: `|split|` pairs with exact HP for the
  owner and percent for others, Showdown-shaped requests (moves with targets, forced switches,
  waits, team preview, rqids), Showdown's error texts, undo, a winner, requests emitted before the
  update; it counts calls made on the main thread and can sleep per turn.
  `t_battle_fixtures.gd` (teams and the strings that must never leak), `t_battle_test_seat.gd`
  (a recording player that answers with `TBattleRandomAI`).
- `tests/pokebw2/battle/test_battle_session.gd`: vs AI, hot-seat, AI vs AI with replay (same log from setup +
  inputs; same seed gives the same AI choices), doubles, team preview, illegal / malformed / stale
  choices, undo, close, forfeit (synthesized and through the backend), cancel mid-turn (returns in
  well under 20 ms, frames keep flowing while the turn finishes, nothing delivered after), a session
  dropped mid-battle, and object / resource / orphan counts after three battles.
- `tests/pokebw2/battle/test_battle_net.gd`: over `TNetLoopback` with 3 ticks of latency and 3 of jitter:
  challenge, decline, cancel, invalid and gone; two clients through a dedicated host; the host
  playing; doubles; illegal, malformed and stale choices and a forged forfeit from outside the
  battle; a player leaving; the turn timeout; the host leaving; a spectator; message sizes (printed).

- `tests/pokebw2/battle/test_battle_partners.gd`: partners against the AI with the scripted backend
  (with and without team preview) and with `TShowdownEngine` to the end: setup and merged team
  order, reduced requests (no other slot's moves, no partner sets, no partner switch targets, no
  slot asked of both), privacy (ally exact HP, AI percentages only), merged inputs, rejections
  (other slot, other's Pokémon, whole side, malformed), undo per partner, forced switches asking
  only the partner concerned, `choose_for` / `hand_to_ai`, exact replay, leaks, Dex released.

- `tests/pokebw2/battle/test_battle_partners_net.gd`: team battles over `TNetLoopback` (3 ticks of
  latency and 3 of jitter): invitation without an AI team or with a team too big (invalid), decline,
  cancel, busy; a dedicated host, the host as inviter and as invited partner; byte-level privacy on
  each partner's wire (raw packets and inflated blobs: never the partner's sets or requests, never
  the AI's sets or exact HP, the ally's exact HP, no whole-side request, no moves for the other
  slot); choosing for the other slot or switching in the other's Pokémon rejected (by number and by
  name) for both partners, a forged choice from outside the battle ignored; a partner leaving (the
  computer plays its slot, the other plays on to the end), both leaving (cancelled), a partner
  timing out (the computer answers once); and a whole battle with `TShowdownEngine` (about 3 s,
  about 22 KB received per partner) checking the same privacy and exact HP for every Pokémon of
  the side against the requests' max HP.

Run with `tests/run.sh test_battle_session test_battle_net test_battle_partners test_battle_partners_net`.

## Real simulator

Online check: `tests/pokebw2/battle/test_battle_online.gd` runs two games
(`scene_lib/capture_net_battle.gd`, host and guest over ENet on this machine) with the real engine
and the battle scene: same winner on both, each side gets its own exact HP and only percentages for
the other's, and the guest's percentages match the host's exact HP. Run the capture script with a
display and `out=<prefix>` for screenshots of both views.

`TBattleSession` builds a `TShowdownEngine` when no backend or `backend_factory` is given, and
`TShowdownRandomAI` is a `TBattleAI`. The engine's static Dex and JS caches are shared by the
process, so a process-wide lock lets one battle simulate at a time (sessions on several threads
take turns); `auto_release` frees the Dex caches when the last open battle closes
(`TShowdownEngine.open_battles()`). `winner` is the player's name, as in Showdown's `|win|` line,
and `winner_side` its side id. `tests/pokebw2/battle/test_battle_real.gd` plays AI against AI in singles and
doubles (about 1.7 s and 3.5 s per battle, the main thread never above 8 ms per frame), a player
seat answering its requests, an exact replay of the record (timestamps aside) and checks that the
caches are released and nothing leaks.

## Battle scene (`addons/tessera_pokebw2/battle/scene/`)

Layout: `BattleScene` (Control, `TBattleScene`) holds `Stage` (Node2D: backdrop, platforms, slots;
the only thing the camera transforms), `Ui` (CanvasLayer) with `Ui/Hud` (a 640x360 Control, not
anchored to the window: HP boxes per layout, message box, command, move, target and party menus,
wait panel), and the logic nodes `Presenter`, `Effects` and `Camera`.

The scene talks only to `TBattleClient`, `TBattleEvent` and `TBattleRequest`. No script in the
folder is `@tool`, and no script creates layout: every visible part is a node of a `.tscn` with
sample content, so the scene shows complete in the editor (and when instantiated without a battle)
and can be moved, restyled or replaced there. Look comes from `battle_theme.tres` (type
variations) and from the `TBattleStyle` / `TBattleData` / `TBattleSpriteProvider` resources.

### B2W2's places (checked 2026-12-06)

B2W2 has no 2D battle backgrounds: every place is a 3D model of `ARCID_BTLV` (`a/0/1/1`), chosen by
`res/battle/backgrounds/{types,fields,stages}.json` (`BtlvEffectBgData` in `btlv_effect.c`): a
zone's `battle_bg` picks a row of `types.json`, and the terrain under the player
(`TILE_CLASS_BATTLE_TERRAINS`, `map_attr.c`: grass 5, cave floor 10, water 6, sand 8, snow 7, ice
13; fishing sets 6, `field_encount.c`) indexes that row's `fieldIds` (the background) and
`stageIds` (the platforms). Caves are `battle_bg` 4 (Chargestone Cave, `seaside_cave`...) and 5
(Challenger's Cave, Giant Chasm's caves, `seaside_cave_2`); the sea routes (Route 17, Route 21)
are `battle_bg` 8.

The places drawn flat for Tessera's stage, in `scene/art/battlebacks/`:

| Set | B2W2 | Background | Platforms |
|---|---|---|---|
| `bw2_grass`, `bw2_grass_eve`, `bw2_grass_night` | route grass (14 routes): type 0, field 0, stage 5, shot at 14:00, 18:00 and 23:00 of a December day (`DS_HOUR`) | `<set>_bg.tscn` with `<set>_backdrop.png`, emulator | `<set>_base0/1.png`, emulator |
| `bw2_cave` | Challenger's Cave's cave floor: type 5, field 5, stage 4 | `bw2_cave_bg.tscn` with `bw2_cave_backdrop.png`, emulator | `bw2_cave_base0/1.png`, emulator |
| `bw2_water` | surfing on the sea routes: type 8, field 8, stage 8 | `bw2_water_bg.tscn` with `bw2_water_backdrop.png`, emulator | `bw2_water_base0/1.png`, emulator |
| `bw2_cave_water` | water in a cave: type 5, stage 9 | (the cave's) | `bw2_cave_water_base0/1.png`, emulator |

The emulator ones are made by `tools/pokebw2/emulator/place_capture.py` (its README has the
steps): every battle of a copy of the ROM uses the field and stage asked for, and a move's
animation is replaced by a script that hides the Pokémon and turns the camera, from its default
place, to thirteen views, showing in each the field alone and the stage alone. As the camera only
turns, each view is reprojected exactly onto the default camera's picture plane; the background
covers the whole area the battle camera shows (640x340 DS pixels drawn at x2, 1280x680, centred on
the screen) and matches the DS pixel for pixel in the default view. Not reproduced: the field's and
the stage's animations (the sea's waves, the water platforms' ripples) are taken out for the shot,
so the pictures are still, at the animations' rest; the type's light by time of day (the sea is
shot by day, Aspertia's light: the patched opening battle happens there); the cave background was
shot from Challenger's Cave's row only (Chargestone Cave, `battle_bg` 4, has field 4).

B2W2 has no night picture: the field and stage are the same 3D models, lit by the zone's field light for the hour (`FieldLightStatus_Get` in `btlv_effect.c`, when the type's `light` is set); the emulator's clock is moved to the hour (`DS_HOUR`, `ds_clock.py`) to shoot each period. Only December's light was shot (the light also changes with the season).

`TBw2BattleScreen.battleback` takes a B2W2 set first when it is there: an open route shows `bw2_grass` (with `_eve` / `_night` by the day period, background and platforms); a cave (`cave` environment
or terrain) shows `bw2_cave`, surfing outside a cave `bw2_water`, water in a cave the cave's
background with `bw2_cave_water`; Essentials' `cave1`, `water` and `cave1_water` otherwise. A set
brings its background as `<set>_bg.tscn`. Other B2W2 places (sand, snow, indoors, the League...)
are not shot yet; the same tool makes them.

NoomEngine's scene, by contrast, builds its battlers, bases and HP-box parts in `@tool` scripts
(`BattleStageView._layout_battlers`, editor preview silhouettes, setters that rebuild on every
inspector change). Positions live in exported numbers (spreads, shifts, offsets) instead of nodes,
so the editor shows what the code draws, not something the user can grab, and a missing node is
silently recreated by code. Here the positions are the nodes.

### Files

| File | Class | Role |
|---|---|---|
| `battle_scene.tscn`, `t_battle_scene.gd` | `TBattleScene` (Control) | Root. `bind(client)`, request flow, menus to choice strings, pad input |
| `t_battle_presenter.gd` | `TBattlePresenter` (Node, child `Presenter` with a `Clock` Timer) | Plays events as a queued timeline |
| `t_battle_state.gd` | `TBattleState` | The battle as this side sees it (mons, active positions, HP, status, boosts, mechanics, weather, terrain, turn) |
| `t_battle_effects.gd` | `TBattleEffects` (Node `Effects`) | The battle's animations; every method is an override point. Mega Evolution and Dynamax play `mega_scene` and `dynamax_scene`, the rest are placeholders |
| `effects/` | `TBattleMechanicEffect`, `TBattleMegaEffect`, `TBattleDynamaxEffect`, `TBattleCutin` | NoomEngine's Mega Evolution and Dynamax / Gigantamax transitions and the trainer's band before them (see Mechanic transitions) |
| `t_battle_layout.gd` | `TBattleLayout` (Node2D `Stage/Singles`, `Stage/Doubles`) | A battle size: `per_side`, its `TBattleSlot` children and the `hud` with their HP boxes |
| `slot.tscn`, `t_battle_slot.gd` | `TBattleSlot` (Marker2D) | One field position: `near`, `index` (a/b/c), `hp_box`, `Sprite` (`TAnimatedSpeciesSprite`) and its `Shadow` child (`TSpeciesShadow`); the marker is the feet point |
| `hp_box_foe.tscn`, `hp_box_player.tscn`, `t_battle_hp_box.gd` | `TBattleHpBox` | Name, gender, level, HP bar, HP numbers (player box only), status and Mega / Dynamax / Tera badges |
| `message_box.tscn`, `t_battle_message_box.gd` | `TBattleMessageBox` | Message line; `MenuSpace` keeps text clear of the command menu; tap emits `advanced` |
| `command_menu.tscn`, `t_battle_command_menu.gd` | `TBattleCommandMenu` | Fight / Bag / Pokémon / Run (Run asks twice) and Back (doubles) |
| `move_menu.tscn`, `move_button.tscn`, `t_battle_move_menu.gd`, `t_battle_move_button.gd` | `TBattleMoveMenu`, `TBattleMoveButton` | Four moves (name, type badge, PP) and Mega / Z-Move / Dynamax / Tera toggles |
| `target_menu.tscn`, `t_battle_target_menu.gd` | `TBattleTargetMenu` | Doubles targets (far row on top) |
| `party_menu.tscn`, `party_button.tscn`, `t_battle_party_menu.gd`, `t_battle_party_button.gd` | `TBattlePartyMenu`, `TBattlePartyButton` | Switch, forced switch, team preview |
| `battle_theme.tres` | Theme | Variations `BattleHpBox`, `BattleMessageBox`, `BattleMenuPanel`, `BattlePartyPanel`, `BattleBadge` (PanelContainer); `BattleMessage`, `BattleTitle`, `BattleName`, `BattleLevel`, `BattleHpText`, `BattleHpTag`, `BattleMoveName`, `BattleMoveInfo`, `BattleBadgeText`, `BattleSmall` (Label); `BattleCommandFight/Bag/Party/Run`, `BattleMoveButton`, `BattleMechanicToggle`, `BattleSmallButton`, `BattlePartyButton`, `BattleTargetButton` (Button); `BattleHpBarHigh/Mid/Low` (ProgressBar) |
| `battle_style.tres` | `TBattleStyle` | Type and status colors, HP thresholds for the bar variations |
| `battle_data.tres` | `TBattleData` | Move types and Max Move names (requests carry neither); override `move_type` / `move_name` to read a Dex |
| `sprite_provider.tres`, `art/placeholder_*.svg` | `TBattleSpriteProvider` | Animated sheets from `animated_dirs`, else `<front_dir or back_dir>/<species id>.png` (and `_shiny`), else the placeholders: B2W2's "?" Pokémon (`art/bw2/pokemon/unknown/`, from pokebw2's `res/pokemon/none` by `tools/pokebw2/import_unknown_species.py`), untinted; with `tint_placeholders` on, `art/placeholder_*.svg` tinted per species can be set instead; icons from `icon_dirs`, else the "?" icon (see Sprites) |
| `../camera/` | `TBattleCamera` (node `Camera`) and its parts | Black 2 / White 2's camera: moves only `Stage`, hides the HUD during move animations, de-duplicates stat effects; see `BATTLE_CAMERA.md` |

### Mechanic transitions (`effects/`)

Ports of NoomEngine's `MegaEvolutionEffect`, `DynamaxEffect` and `MegaCutin`.

- **Drawing**: lights are bands built point by point (`_draw_ribbon`: a width and a colour per
  point, drawn as quads), so they can end in fine points: `_draw_glow_ribbon` (soft band, band and
  white core) for the rings and sweeps, `_draw_ray` (a needle) for the falling and bursting rays
  of both effects. The Mega Evolution was redrawn after the user's references and no longer
  matches NoomEngine's: rings whose far half goes behind the Pokémon, sweeps across the screen,
  beams rising from the ground, four-point sparkles and diamonds, and a white silhouette inside a
  halo instead of an opaque sphere (`orb_solid` brings the sphere back). Its own drawing uses an
  additive material.

- **Layers**: the effect node is added to the slot's layout as its last child and draws in front of
  every Pokémon. `setup` adds sibling nodes named `Effect*` inside the layout: `EffectFade` before
  the first slot (the stage fade, over the platforms and under every Pokémon), `EffectBack` right
  before the Pokémon's slot and, for Dynamax, `EffectAura` right after it. Draw order is tree
  order (nothing uses `z_index`), and everything is in the layout's coordinates, so the camera
  moves it with the stage. The effect frees its layers when it leaves the tree.
- **Sprite**: the Pokémon is flattened to one colour with `silhouette.gdshader` (a material set on
  the slot's sprite only while it is needed); the light outline and the Dynamax aura are a copy of
  the sprite with `outline.gdshader`, which reads only inside the sheet cell on screen.
- **Mega Evolution** (`-mega`): Showdown sends `detailschange` first; when `-mega` for the same
  Pokémon is next in the queue the presenter keeps the sprite change (`_pending_forms`) and hands
  it to `TBattleEffects.mega(slot, swap)`, which calls it under the light. Order: the trainer's
  lines (own side: `mega_cutin_scene` and `mega_call_keys`; other side: `BATTLE_MSG_MEGA_REACT`),
  camera focus, `darken`, `envelop(swap)`, HP box refresh (the Mega badge), `BATTLE_MSG_MEGA`,
  `mega_end` (`restore`), camera release.
- **Mega Rayquaza**: it holds no Mega Stone (it only needs Dragon Ascent), so `-mega` comes with
  an empty item. The Key Stone lines and the Mega Stone line are replaced by
  `BATTLE_MSG_MEGA_WISH` ("{trainer}'s fervent wish has reached {pokemon}!", Showdown's text): in
  the trainer's band on the own side, as a plain message on the other.
- **Primal Reversion** (`-primal`, Kyogre with the Blue Orb and Groudon with the Red Orb): it
  happens by itself when the Pokémon enters, with no Key Stone and no trainer, so there are no
  lines before it. `switch`, `detailschange`, `-primal` arrive in a row; the sprite change is kept
  like a Mega Evolution's and `TBattleEffects.primal(slot, swap)` plays it, then
  `BATTLE_MSG_PRIMAL`. `_play_transition` is the shared part of both.
- **When they trigger** (the simulator's rules, checked against the real engine by
  `tests/pokebw2/battle/test_battle_legend_conditions.gd`):
  - Rayquaza gets the Mega option (`canMegaEvo` in its request) when it knows Dragon Ascent, holds
    anything but a Z-Crystal (or nothing) and the battle has `mega_rayquaza` on (the default; it
    adds the `+Past` rule). The player chooses it with a move (`move N mega`); it Mega Evolves
    during that turn, before its move. It is the side's one Mega Evolution: after it no other
    Pokémon of the side can Mega Evolve, and after another one Rayquaza cannot.
  - Kyogre with the Blue Orb and Groudon with the Red Orb revert when they enter the field (also
    as leads, before turn 1), with nothing to choose. On the bench they stay normal. It happens
    once: they come back in already primal. The other's orb, no orb, or another species holding
    the orb do nothing, and the orb cannot be removed from its owner (Knock Off leaves it). A
    Primal Reversion does not use up the Mega Evolution, and both can revert in one battle.
  - Ditto never reverts or Mega Evolves as a copy, even holding the orb: the orb looks at the
    holder's own species and a transformed Pokémon is left out, and the Mega option needs the
    holder's own species and moves. With the move Transform it copies whatever the target is then
    (a primal Groudon gives `Groudon-Primal`). With Imposter it transforms as it enters; when both
    lead, that is before the other's Primal Reversion, so it stays a normal Groudon facing a
    primal one, and when it enters later it copies the primal form. The scene shows the copied
    sheet, keeps Ditto's name in the HP box and plays no transition on it (checked in
    `test_battle_mechanic_effects.gd`).
- **Scenes per species**: `TBattleEffects.species_scenes` maps a base species id to its own
  transition, used for its Mega Evolution or Primal Reversion instead of `mega_scene`:
  `primal_kyogre_effect.tscn` (blues), `primal_groudon_effect.tscn` (reds) and
  `mega_rayquaza_effect.tscn` (greens and gold). They are `TBattleMegaEffect` with other colours.
  The primal ones also show their icon over the Pokémon when the light bursts (`symbol_texture`:
  `icon_primal_kyogre.png` and `icon_primal_groudon.png`, Essentials' battle icons, cut to their
  used pixels); Rayquaza has none. A scene can show a character instead (`symbol`, drawn with
  `symbol_font`). The colours are a Tessera choice: the games play Omega Ruby / Alpha Sapphire's
  3D sequences, which are not reproduced.
- **Filtering**: the slot's `Sprite` sets `texture_filter` to nearest, so species pixel art stays
  sharp in any viewport (a `SubViewport` filters linearly unless told otherwise, whatever the
  project setting says). The effects set linear on themselves and their layers for their gradient
  lights, and nearest on what is pixel art (the sprite copy, the Ball, the icon).
- **Dynamax** (`-start|...|Dynamax[|Gmax]`): the trainer's lines (own side: `dynamax_cutin_scene`
  and `dynamax_call_keys`, or `gigantamax_call_keys`), `TBattleEffects.dynamax(slot, true, ...)`
  (`begin`: darken, recall into the Ball, charge; `burst(grow)`: the slot gets `dynamax_scale`,
  `dynamax_tint` and the Gigantamax sheet), HP box refresh, `BATTLE_MSG_DYNAMAX`,
  `dynamax_settle`. The effect then stays as the aura; `-end` plays `shrink(restore)`. The aura
  frees itself when the slot shows another Pokémon, its size is reset or the sprite is hidden (a
  faint or a switch without an end event).
  - **A trainer's Pokémon** (`TBattlePresenter.foe_comeback`, set by `TBw2WildBattle` in a
    trainer battle): between `begin` (the Pokémon goes into its Ball) and `burst`, the trainer comes
    back on the stage (`_trainer_back(class, true)`: no camera move, the HUD left hidden),
    `BATTLE_MSG_WITHDREW` is said, the trainer goes (`trainers_leave`, effect 0x239) and the Ball is
    thrown as a trainer sends a Pokémon out: B2W2's Ball spinning where it opens (effect 008, the
    particles of `send_out`), `TBattleEffects.dynamax_ball_size` (2) times as big and tinted
    `dynamax_ball_tint`. The effect then only opens it (`TBattleDynamaxEffect.ball_thrown`): the
    Dynamax energy, the growth in steps, the landing and the cry. B2W2's foe trainers have no
    throwing frames (their sprites have two sequences, appearing and standing). The ability
    pop-ups are hidden as a Dynamax starts.
  - **Camera**: Kuronia's effect focuses the Pokémon (`TBattleCamera.focus`) and, for a foe,
    keeps the focus until the energy is out, then goes back to the default framing. The giant is
    fitted under `TBattleEffects.dynamax_top_margin` (Kuronia: 36 pixels from the top of the screen
    as the camera shows it, `fit_giant(slot, true)`), never under `giant_min` (0.8) times its
    usual size: a big Gigantamax sheet may be drawn smaller than its usual size. `TBattleSlot.giant`
    says it is Dynamaxed (its aura stays while it is set).
- **Dynamax raid** (`raidbattle SPECIES LEVEL [gmax]` or `raidbattle ID` with a wild Pokémon file `res://data/wild/<id>.json` in PKS, or the context key `raid` of
  `TBw2WildBattle`): Showdown has no raid rules, so `TBw2WildEngine` adds them. The foe gets the
  `dynamax` volatile before the first turn with `turns = RAID_TURNS` (`_raid_begin`, on
  `battle.endTurn`), so it never ends. The
  presenter (`raid`, `raid_gigantamax`) shows it giant from its first frame
  (`TBattleEffects.dynamax_at_once`: size, colours, the Gigantamax sheet and the aura, no
  transition) and drops the Dynamax line. Its HP box uses `raid_plate_texture`
  (`hpbox_raid_foe.png`, `make_dynamax_hp_box.py`): `raid_stretch` parts grow by
  `raid_extra_width`. The player has one Pokémon on the field (1v1). No Ball can be thrown during
  the battle (`BW2_BATTLE_BALL_RAID`, in the bag and in the engine). Once it is beaten, as in Sword
  and Shield, `TBw2WildBattle._raid_catch` brings it back at its usual size, asks
  (`BW2_BATTLE_RAID_ASK_CATCH`, `TMessage.ask`), lets the player pick a Ball from the battle's bag and
  throws it once: B2W2's capture (`TBw2Capture.attempt`) with the foe at 1 HP and no status; if it
  breaks free it is gone (`BW2_BATTLE_RAID_GONE`). A species with one of `raid_sure_catch_tags`
  (Showdown's tags: Restricted Legendary, Sub-Legendary, Mythical) is caught for sure, as in Sword and
  Shield's Dynamax Adventures; empty, every species gets the one throw. Not interactive:
  `raid_ball_answer`.
  - **Barrier** (Sword and Shield's Max Raid shields; context `raid_shields`, default 3 segments,
    `raid_shield_at`, default `[0.5]`, `raid_shield_damage`, default 0.25): when the foe's HP falls
    to a fraction the hit that gets there stops at it (`_raid_damage`, on the actions'
    `getDamage`) and the barrier goes up (`|-bw2raidshield|<ident>|<segments>`, written after the
    damage by `_raid_spread_damage`, on `battle.spreadDamage`). While it stands a move's damage is
    multiplied by `raid_shield_damage` (never enough to make it faint) and each hit breaks a
    segment, a Max Move two
    (`|-bw2raidbreak|<ident>|<left>`); the last one lowers the foe's Defense and Special Defense
    two stages. The battle shows the segments on the foe's box (`TBattleHpBox.raid_shield`, a
    `TBattleRaidShield`: Kuronia's `raid_shield.tscn` under the long plate, one
    `raid_shield_segment.tscn` per segment, `art/battle/raid_shield.png` drawn for it), with the
    lines `BW2_BATTLE_RAID_SHIELD` and `BW2_BATTLE_RAID_SHIELD_GONE`. Its sounds are B2W2's:
    Reflect's (`SEQ_SE_W112_02`, `reflect.s`) when it goes up and the shatter of Brick Break's
    last hit (`SEQ_SE_W368_01`, `brick_break.s`) when segments break, both already rendered in
    `effects/bw2/sfx` by the pokebw2 tools.
  - **Actions a turn**: the foe acts once when the raid is fought alone, as in Sword and Shield,
    and twice when a team fights it (`TBw2WildEngine.raid_actions_for(players)`, from the
    context's `raid_players`, 1 by default; `raid_actions` overrides it). Raids fought by a team
    (players together, as the multiplayer follow) are not built yet: this is their rule. With 2 or
    more, before the end of each turn
    (`_run_action`, on the `residual` action) the foe uses one more of its damaging moves with
    PP, at random on the battle's numbers, as a Max Move while Dynamaxed (`|-bw2raidagain|<ident>` and
    `BW2_BATTLE_RAID_AGAIN` before it). Sword and Shield's foe does not move twice; its extra
    actions cancel stat changes, which is not done.
  - Not kept: several players and the four on one side, the ten-turn limit, the foe's immunity to
    status while the barrier stands.
- **Terastallization and Z-Power**: `TBattleEffects.tera_scene` and `z_scene` are optional scenes
  of a game's own (empty: the built-in pulse). A scene with `terastallize(slot, speed, color)` or
  `z_power(slot, speed)` is instanced and awaited; the Z one stays until
  `z_power_end(slot)` calls its `end()`, after the two lines `BATTLE_MSG_ZPOWER` and
  `BATTLE_MSG_ZPOWER_MOVE`. A foe trainer's Mega Evolution says `BATTLE_MSG_MEGA_REACT_TRAINER`.
- **In the game's battles**: Dynamax and Terastallization are off unless `FLAG_BATTLE_DYNAMAX` /
  `FLAG_BATTLE_TERA` are on (`TBw2Flags`; context keys `dynamax`, `terastal` of
  `TBw2WildBattle`): the engine then allows Dynamax and leaves out the `Terastal Clause`.
- **HP box extras** (`TBattleHpBox`, all optional): `type_icons` / `type_textures` / `type_backs`
  show the Pokémon's types (the Tera type with `tera_type_shown`), `lone_type_icon`,
  `lone_type_parts` and `multi_type_parts` switch the pieces of one-type and two-type layouts,
  and a change of types slides `type_group` out by `type_hide_offset` and back in
  `type_change_time`. `mega_badge_species` gives a species its own badge picture (the primal
  symbols) and the badge pops in over `mega_appear_time`.
  `plate` and `dynamax_plate_texture` swap the box's plate picture while the Pokémon is
  Dynamaxed (Kuronia's red plates), and put the box's own back when it ends.
- **Speed**: every tween and the effects' clock use the presenter's `speed`. At speed 0, without
  the scene, or with a hidden sprite, `TBattleEffects` applies the change at once (the old pulse
  and red flash) and the presenter only records the trainer's lines.
- **Assets**: `effects/ball.png` (eight 32x64 frames, the first is shown), `effects/sfx/` and the
  provisional portrait `effects/cutin_trainer.png` come from NoomEngine. Sounds play on the `SFX`
  bus when the project has one.

`tests/pokebw2/battle/test_battle_mechanic_effects.gd` plays both at 8x: order of the lines, badge
only after the Mega Evolution, every Dynamax phase, the aura and that sprite, stage and layers are
restored; then a real battle (Rayquaza, Kyogre with the Blue Orb, Groudon with the Red Orb): the
wish line, no trainer lines for the Primal Reversions, each species' scene and symbol, and the
form sheets. `scene_lib/capture_mechanic_effects.gd` plays the sections named after `--` (`mega`,
`dynamax`, `legends`, `ditto`, `weather`, `rooms`, `terrains`) and saves a frame every 12 (needs a
display); with no section it lists them and plays nothing.

### Weather (`effects/bw2/`)

A weather that starts plays Black 2 / White 2's effect, with its particles, fades, sounds and
timing. B2W2 has four (`sWeatherStartTable` in pokebw2's `btl_client.c`): sun, rain, hail and
sandstorm, played when the weather starts and never on the turns it goes on.

- **Source**: NoomEngine's `tools/battle/build_bw2_effects.py` reads pokebw2's effect scripts
  (`res/battle/animations/effects/055.s` rain, `056` hail, `057` sandstorm, `058` sun) and their
  SPL particles (`res/particles/btlv_effvm_particles/`: 411 rain, 428 hail, 371 sand, 412 sun).
  Copied here from NoomEngine's template: `bw2_effects.json` (those four entries),
  `particles/<N>/particles.json` with its textures, and `sfx/be_se_017..020.ogg`.
- **`TSplEmitter`** (Node2D): typed port of NoomEngine's `SplEmitter`, a translation of pokebw2's
  `lib/spl`: emission shapes, the DS random generator, scale / colour / alpha / texture
  animations, child particles, billboards and polygons, 60 steps per second. Particles are a
  typed inner class instead of dictionaries.
- **`TBw2EffectPlayer`** (Node2D): typed port of `Bw2EffectPlayer`. Runs the script's commands:
  `palette_fade` (the stage fades towards a BGR555 colour, `evy` out of 16: a layer named
  `EffectFade` drawn before the first slot), `mcss_pal_fade` (every Pokémon, with
  `silhouette.gdshader`), `se`, `emitter`, `wait_frames`, `wait`. Rain and hail darken the stage to
  10/16; sun and sandstorm tint stage and Pokémon yellow to 6/16. Camera commands are not handled
  (the weather scripts have none).
- **Placement**: these particles are screen effects (`EmitterAddOrtho`: x from -4 to 4 and y from
  -3 to 3 on the DS screen). `TBattleEffects.weather_center` is where the middle of the DS screen
  goes and `weather_px_per_unit` the size of a unit: 80, so the 8 units fill the 640 pixels of the
  stage (NoomEngine uses 64, twice the DS pixel). The player is the last child of the layout, over
  the Pokémon and under the HUD.
- **Flow**: `-weather|X` → `TBattleEffects.weather(id, upkeep, layout)` (awaited) → the message.
  `weather_effects` maps Showdown ids to effects. `snowscape` → `hail`, `primordialsea` → `rain`
  and `desolateland` → `sun` are Tessera's choice (B2W2 has none of them); `deltastream` has no
  effect. Nothing plays with `[upkeep]`, at speed 0 or for a weather that ends.
- **Damage** (the simulator's rules, `tests/pokebw2/battle/test_battle_weather.gd`): at the end of
  each turn sandstorm takes 1/16 of the max HP from every Pokémon that is not Rock, Ground or
  Steel, and hail from every one that is not Ice; one immune type is enough. Magic Guard,
  Overcoat, Safety Goggles and the weather's own abilities (Sand Veil, Sand Rush, Sand Force; Ice
  Body, Snow Cloak) protect too. Rain, sun and snow hurt nobody.

- **The map's weather** (`TBw2WildBattle.field_of`, as La Base de Sky's `pbPrepareBattle` and
  `OVERWORLD_WEATHER_SETS_BATTLE_TERRAIN`): rain and downpour → rain; thunderstorm → rain and
  Electric Terrain; snow and blizzard → snow; sandstorm → sandstorm; harsh sun → sun; fog → Misty
  Terrain (Showdown has no fog). Read from `TWeather.current(map)` unless the context gives
  `battle_weather` / `battle_terrain`. `TBw2WildEngine` starts them after the first action (after
  the send-outs, before abilities, with the "started" lines), with no end; as Sky's
  `DEFAULT_WEATHER_AND_TERRAIN_CANNOT_BE_REPLACED`, only a primal weather replaces it, and it comes
  back when that one ends. Sky's continuous weather animation (every 600 frames) is not done.

### Field effects (`effects/field/`)

Terrains (`TBattleTerrainEffect`) are Tessera's own. After the room, their layer of light stays at
`lasting_strength` (0.3) of its strength while the terrain lasts (`persistent`, group `terrain`), so
a terrain started by the map (a storm's Electric Terrain) is seen on later turns; `TBattleEffects.field`
stops it when the terrain ends or another replaces it.

`-fieldstart` plays the scene `TBattleEffects.field_scenes` has for the effect's Showdown id, on the
layout shown and before the message; `-fieldend` ends a persistent one. `TBattleFieldEffect` is
the base: `setup`, `start` (awaited), `stop`, `persistent` and `group` (effects of one group
replace each other).

- **Rooms** (`TBattleRoomEffect`; `trick_room.tscn`, `wonder_room.tscn`, `magic_room.tscn`): Black
  2 / White 2's move animations (pokebw2 `res/battle/animations/moves/trick_room.s`,
  `wonder_room.s`, `magic_room.s`). All three are the same kind: everything fades to black
  (`PaletteFade`, 16 levels, one every 2 frames), the stage is replaced by a full-screen background
  (`LoadBg`), it fades back in, the room is held (Trick Room 50 frames, still; the others 100 and
  80 frames while the background scrolls, `BgMove`), and the same fades bring the stage back.
  - Backgrounds: `bw2/bg/*.png`, composed from `res/graphics/btlv_effvm_bg` screens 165, 195 and
    198 (`N.nscr` tile map read 32 tiles wide, `N+1.png` tiles, `N+2.pal` palette whose six banks
    start at bank 8), 256 pixels wide, drawn at 2.5x so they fill the 640-pixel stage.
  - Sound: Trick Room plays B2W2's own (`bw2/sfx/w295_02.ogg`, `SEQ_SE_W295_02` rendered with
    NoomEngine's `tools/rpg/nds_sseq.py`). Wonder Room and Magic Room play Pokémon Essentials'
    (`field/sfx/wonder_room.wav`, `magic_room.wav`, from `Audio/SE/Anim/PRSFX- <move>.wav` of the
    user's Essentials base) in place of B2W2's `SEQ_SE_W470_WA` and `SEQ_SE_W054_01`.
  - The background is a layer before the first slot, so the Pokémon are drawn over it and stay in
    view. B2W2 hides them in Trick Room and blinks them in the other two; here they stay
    (`hide_pokemon`) and shimmer at `flicker_alpha` while drifting sideways.
  - The moves' camera commands are not run here: the move's own camera track plays before.
- **Terrains** (`TBattleTerrainEffect`, which extends `TBattleRoomEffect`; `electric_terrain.tscn`,
  `grassy_terrain.tscn`, `misty_terrain.tscn`, `psychic_terrain.tscn`): made for Tessera, B2W2 has
  none. They play like the rooms: the same fades through black, a full-screen background with the
  Pokémon standing on it, held for 80 frames, and back. The background is not a picture:
  `_make_background` returns a `ColorRect` over `area` with `terrain.gdshader`, drawn after the
  user's references (the terrains of the 3DS games): a bright, hazy field of the terrain's colour
  (`color_a` / `color_b`), a glowing band at `horizon` and a soft light on the floor, plus a detail
  by `mode`: a crackling grid on the floor in perspective, grass swaying on the floor with faint
  vines on the wall, drifting fog, ripples. Over the Pokémon, the child `TerrainFront` (additive,
  `show_behind_parent` so the black of the fades covers it) draws the terrain's own effects,
  spread over `screen`: motes rising from the floor for Electric and Grassy (`mote_color`,
  `mote_speed`), banks of fog crossing and sparkles for Misty, diamonds floating up for Psychic
  (`piece_count`, `effect_strength`). What lies on the floor goes under the Pokémon instead: the
  rings of Psychic Terrain are drawn by `TerrainFloor`, a child of the room's layer. They use nothing
  of the stage's backdrop (a placeholder that will be replaced) and leave nothing on it. Sound:
  `field/sfx/<terrain>.wav`, Essentials' `PRSFX- <Terrain>.wav`.
- **Not animated**: Gravity, Mud Sport and Water Sport have B2W2 animations of another kind (3D
  and per-Pokémon particles) that are not ported; they only show their message.

`tests/pokebw2/battle/test_battle_fields.gd` plays them in real battles: order, the fades, that
the Pokémon stay in view over each room and terrain and come back in place, that each terrain
fills the screen with its shader, and that nothing is left on the stage. `scene_lib/capture_mechanic_effects.gd -- rooms terrains` saves the
frames.

### Flow

- `bind(client)` resets the presenter's state for `client.side`, picks the layout from
  `client.format` (`doubles` / `triples` in the id, corrected by a `|gametype|` event), maps each
  slot to a position (`near` slots are `client.side`, the others the opponent: `p1a`, `p2b`...),
  clears the samples and takes `client.last_request` if one is pending.
- `events_received` goes to `presenter.enqueue`. The presenter applies each event to
  `TBattleState`, then shows it and awaits it (message hold, HP tween, effect) before the next.
  `speed` scales every duration (0 = instant). Messages are translation keys with named arguments;
  Pokémon of the other side are named through `BATTLE_FOE_NAME` and the first letter is capitalized.
  Event types without a case only update the state. `play(event)` can be overridden.
- A message is typed into `TBattleMessageBox`'s label laid out whole before the first letter
  shows (`visible_characters_behavior = VC_CHARS_AFTER_SHAPING`, set by the script): each word is
  typed on the line where it ends, never started on one line and moved to the next when it stops
  fitting. pokebw2's battle texts have their line breaks written in the message data
  (`res/text/system/0018.txt`, "It's super effective on\n{0102:0}!"), and `BtlvScu_StartMsg`
  (`btlv_scu.c`) gives the whole string to a `PrintStream`, which only reveals it letter by letter.
  Tessera's CSV texts have no breaks (they are translated and names vary in length), so the label
  wraps them on the full text instead. Checked by `test_battle_scene` ("message wrap").
- The silent `-heal` the simulator sends right after `-start|...|Dynamax` and `-end|...|Dynamax`
  (`conditions/dynamax.gd`: the HP grows by the Dynamax Level ratio and goes back) only moves the
  HP bar: no heal effect, no heal sound and no message. Any other silent `-heal` with no source is
  still shown as an item used from the Bag.
- `request_received` is stored and opened when the presenter is idle (one deferred call later, so
  events emitted in the same frame are played first, whatever order the client used). WAIT shows
  the waiting text; TEAM_PREVIEW the party menu (leads, then the rest: `team 213456`); MOVE and
  SWITCH go slot by slot. Slots that cannot act send `pass` (fainted or commanding in a MOVE
  request, not forced or no Pokémon left in a SWITCH request). Back goes from a submenu to the
  command menu, from targets to moves, and from a slot to the previous one that was not a pass.
  Only one slot per turn can use each mechanic; switch targets already picked are disabled.
- Choices: `move N`, `move N T` (only when the move's target type needs one in doubles:
  `normal`, `any`, `adjacentFoe`, `adjacentAlly`, `adjacentAllyOrSelf`; foes `1`, `2`, own side
  `-1`, `-2`), then the flag `mega` / `megax` / `megay` / `ultra` / `zmove` / `dynamax` /
  `terastallize`; `switch N`; slots joined with `, `. Sent with `client.choose`; the wait panel's
  Cancel calls `client.undo` and starts the request again (hidden when `no_cancel`).
  `choice_rejected` reopens the request and shows the reason. Run calls `client.forfeit`.
- `ended` waits for the presenter to finish, closes everything, shows `tr(client.end_reason)` when
  set and emits `finished(winner)`.
- Input: buttons work with mouse and touch (mouse emulation). In `_unhandled_input`, `pad_a`
  presses the focused button (or skips the current wait), `pad_b` / `ui_cancel` go back, D-pad and
  left stick become `ui_*` focus moves pushed to the scene's viewport. Each menu focuses its first
  enabled button when it opens. Pad actions are checked with `InputMap.has_action`, so the scene
  also runs in projects without them.
- Partners: bound to a partner seat (`client.is_partner()`), the scene shows the whole field but
  opens menus only for the request's `slots` (the partner's slots are sent as `pass`, never opened,
  so a forced switch of the partner's slot opens nothing); Back never goes into the partner's slot;
  targets may still be the ally. While the request leaves slots to the partner (`partner_slots`,
  also the WAIT a partner gets when only the other must switch) the waiting text is
  `BATTLE_WAITING_PARTNER`. The party menu lists the partner's Pokémon tagged
  `BATTLE_PARTY_PARTNER` and disabled; team preview picks one lead (`preview_leads()`) and sends
  only the seat's own positions. Both partners on one machine share one scene:
  `bind_partners(client_a, client_b)` plays events and the end from `client_a` and opens each
  partner's request in turn (`controller` is the client choosing now: a first when both choose,
  a WAIT dropped while the other partner chooses); choices, Cancel (undo) and rejections go to and
  come from that partner's own client, and the waiting text is the plain `BATTLE_WAITING`.
- **Held turns**: a Pokémon held to a move (the second turn of Fly or Dig, Hyper Beam's recharge,
  Outrage, Petal Dance) is not asked: `TBattleRequest.ActiveSlot.is_locked()` (trapped, one move
  that the engine names without PP, not Struggle) and `TBattleScene._next_slot` answers `move 1`
  for it without opening the menu; in doubles only the partner is asked, and Back does not return
  to the held one. B2W2 does the same (seen in the game with no button pressed: after "avoided the
  attack!" comes "used Dig!", after the foe's turn "must recharge!"; in a double battle the second
  turn only asks "What will <partner> do?").
- **Two-turn moves** (`-prepare`): the line of the move's own first turn is said first
  (`BATTLE_MSG_PREPARE_<MOVE ID>`: "burrowed its way under the ground!", "flew up high!"...;
  `BATTLE_MSG_PREPARE` when the move has none), then its animation's first variant plays, as in
  B2W2. A Pokémon the animation left hidden, or the user of one of `AWAY_MOVES` when another
  animation set (or none) was played, is away (`_away`; Sky Drop's target with it, `_carried`)
  and is shown again by the strike's animation, or by the presenter when it has moved, cannot
  move, faints or leaves. A target an animation leaves hidden without being away (Dragon Rush) is
  back when it takes the damage (B2W2's damage blink, `BtlvEffect_BlinkTask`), and nobody starts a
  turn hidden unless away (Sky Drop failing on a Pokémon too heavy).
  When the wait is skipped (Solar Beam in the sun, a Power Herb) Showdown writes the strike as
  `-anim` after the `-prepare`: the presenter plays its second variant there, so the charge and the
  hit play in the same turn as in B2W2 (before 2026-12-06 `-anim` was silent and only the charge
  showed).
- Cost: no `_process` except the animated sprites (see Sprites) and the camera while it moves or
  the player is choosing (see `BATTLE_CAMERA.md`); idle costs nothing else. Allocation happens only when an event plays
  (message strings, a `Tween` per animation).

### Hit sounds

A hit sounds by how well the move worked, as B2W2 (`btlv_core.c`, `BtlvCore_PlayDamageSE`:
`SEQ_SE_KOUKA_M` normal, `_H` super effective, `_L` not very effective) and pokeemerald
(`effectivenesssound`): `TBattlePresenter.hit_sound`, `hit_super_sound` and `hit_weak_sound`
(`_play_hit_sound`). None of B2W2, pokeemerald or Essentials has a sound of its own for a critical
hit: it sounds by its effectiveness and only its line says it.

The files (`audio/se/hit_normal.ogg`, `hit_super.ogg`, `hit_weak.ogg`) are the owner's
(2026-11-30, from `~/Documents/GitHub/audios`), cut where they start sounding (the normal one had
93 ms of silence, the weak one 16 ms). B2W2's own cannot be rendered whole: each has a part on the
PSG noise channel, which `tools/pokebw2/import_ui_sounds.py`'s renderer lacks.

### Sprites (`addons/tessera_pokebw2/battle/sprites/`)

Battle Pokémon are animated exactly as in NoomEngine (`addons/nova_battle/stage/species_sprites.gd`,
`animated_species_sprite.gd`, `species_shadow.gd`), ported with types and no `@tool`:

| File | Class | Port of |
|---|---|---|
| `t_species_sheet.gd` | `TSpeciesSheet` (RefCounted) | `SpeciesSprites.sheet_info`, `frame_at`, `cycle_time`, `frame_rect`, `ground_point`: one sheet with its grid, frames with content, used box, MCSS origin and timeline |
| `t_species_sheets.gd` | `TSpeciesSheets` | `SpeciesSprites.animated_path`, `icon`, `sheet_meta`: paths for species + side + shiny + female with the same fallbacks |
| `t_animated_species_sprite.gd` | `TAnimatedSpeciesSprite` (Sprite2D) | `AnimatedSpeciesSprite`: `setup`, `speed`, `loops`, `restart`, `freeze`, `visible_size`, `visible_center` |
| `t_species_shadow.gd` | `TSpeciesShadow` (Sprite2D) | `SpeciesShadow` |

- **Sheets.** `templates/pokebw2/assets/bw2/pokemon/animated/<id>/` holds NoomEngine's template
  sheets as they are (B2W2 MCSS puppets baked by NoomEngine's `tools/extract/bw2_pokemon.py`):
  `front.png`, `back.png`, `_shiny`, `_female`, `_female_shiny`, and `front.json` / `back.json`
  shared by all variants of a side. Species: Pikachu, Charizard, Lucario, Eevee, and the forms
  `charizardmegax`, `lucariomega`, `charizardgmax`, `pikachugmax`, `eeveegmax`, `gengargmax`,
  `laprasgmax`, `snorlaxgmax`. Kyogre, Groudon, Rayquaza and Ditto are baked from `pokebw2` with the same
  tool (`python3 tools/extract/extract_bw2.py pokemon --sprites kyogre,groudon,rayquaza,ditto --destino
  <dir>` in NoomEngine, then `<dir>/graphics/pokemon/{animated,icons}` copied here); their forms
  `kyogreprimal`, `groudonprimal` and `rayquazamega` are not in B2W2 and have no animated sheet
  in PokemonGodotPersonal either, so they are the still 96x96 Essentials sprites
  (`Pokemon_data_from_essentials/{Front,Back}[ shiny]/<species>/<species>_1/`), as `lucariomega`. Icons: `templates/pokebw2/assets/bw2/pokemon/icons/<id>.png`.
  In a game project the template lands at `res://assets/bw2/pokemon/...`; `sprite_provider.tres`
  lists both that folder and Tessera's own (`res://templates/pokebw2/...`) in `animated_dirs` /
  `icon_dirs`, so the same scene works in both.
- **`.json`.** `{"fps": 60, "frame_size": [w, h], "columns": n, "frame_count": n, "origin": [x, y],
  "sequences": [{"loop": true, "loop_start": i, "frames": [[frame, ticks], ...]}]}`. Cells are
  `frame_size`, `columns` per row; sequence 0 is played: `[frame, ticks]` at 60 ticks per second,
  looping from `loop_start`. `frame_at(t)` adds 0.0001 to the tick count (so 0.1 s × 60 is not
  5.9999), as NoomEngine does. Sheets without `.json` (the Mega and Gigantamax forms here) are
  160 px square cells shown one every 0.12 s; an image that does not split that way is one frame.
- **Scan.** Once per sheet the image is read: frames with content (`frames`) and the union of their
  used pixels (`used`). The feet (bottom center of `used`) go on the node origin, so every frame
  stands on the slot marker. Still images stand on their bottom center.
- **Resolution.** `TBattleSpriteProvider.sheet(species, back, shiny, female)` takes a Showdown name
  or id. `toID` gives the folder (`Charizard-Mega-X` → `charizardmegax`, `Charizard-Gmax` →
  `charizardgmax`); a name with a form then tries the base species (`Charizard-Mega-Y` →
  `charizard`). Inside a folder: `<side>_female[_shiny]` (female), `<side>[_shiny]`, then `<side>`
  for a shiny without its own sheet. Then the still `front_dir` / `back_dir` images, then the
  placeholder (tinted). Results are cached per key and per path, so the `.json` and the image scan
  happen once. `still()` cuts frame 0 to its used box and `icon()` takes the first icon frame
  (party menu: icon, else still).
- **Scale.** Sheets are DS pixels shown at ×2 (`TSpeciesSheet.ANIMATED_SCALE`, NoomEngine's
  `animated_scale`) times one scale per layout and side, the `Sprite` node's scale in
  `battle_scene.tscn`: singles near 1.15, far 0.74; doubles near 0.72, far 0.7. NoomEngine uses
  1.5 near and 1 far, but puts the player's feet 34 px lower, mostly under the message box; here
  the whole sprite is visible, so the scales are the largest that keep Charizard (the biggest
  regular sheet) clear of the foes, the other near Pokémon and the foe HP boxes. Species keep
  their native relative sizes and the same pixel size: every sheet (with or without `.json`, Mega
  and Gigantamax cells included) is drawn at x2 times that scale, and nothing is ever resized per
  species. Gigantamax forms and Dynamax (x1.6 on top) are giant on purpose and may cover the foe's
  HP box, as in the games; the placement test checks every other species and Mega form.
- **In battle.** Back sheets for the near side, front for the far side; shiny and female from the
  details. Switch-in shows the sheet from frame 0. Form changes (`detailschange`,
  `-formechange`, Mega, Primal, Tera forms) swap the sheet. Gigantamax (`-start|...|Dynamax|Gmax`,
  Showdown sends no `detailschange`) shows `<species>-Gmax` until `-end`, as NoomEngine's battle
  scene. Dynamax: red flash (`dynamax_flash`) while growing to `dynamax_scale` 1.6, then
  `dynamax_tint`. Faint, as NoomEngine's `BattleStageView.faint`: `freeze()` (the current frame
  becomes a region), the shadow fades in 0.12 s, the sprite sinks at 160 px/s cut 8 px below its
  feet and fades.
- **Shadow.** `TSpeciesShadow` is a child of the sprite drawn behind it (`show_behind_parent`) that
  copies texture, grid, frame, region and offset; its own transform in `slot.tscn` /
  `battle_scene.tscn` is the look (far: `scale.y` 0.36, `skew` 38°; near: 0.65 and 42°; black at
  48 %), NoomEngine's values from B2W2's `mcss.c` and battle camera.
- **Cost.** `TAnimatedSpeciesSprite` processes only while playing, visible and with more than one
  frame; a frame step is a float add, a loop over packed arrays and a `frame` set (no
  allocation). The shadow never processes: the sprite pushes its frame.
- **Editor.** No `@tool`: the slots show their saved sample (the placeholder silhouette and its
  shadow).
- **Not ported (as in NoomEngine):** B2W2's idle nodes and sequences 1 and 2.

### Tests

`tests/run.sh test_battle_sprites`: no `@tool` / `:=` in `sprites/`; Pikachu's timeline gives
NoomEngine's frames at chosen times, and every tick over 15 s of Pikachu, Charizard, Lucario and
Eevee (front and back) matches a copy of NoomEngine's `frame_at`; sheet layout from the `.json`;
resolution of forms (`charizardmegax`, `charizardgmax`, base fallback for `Charizard-Mega-Y`),
female and shiny variants, cache, placeholder fallback and tint, icons and stills; sheets without
`.json` (160 px grid, 96 px single frame); feet on the origin, frame steps, loops, speed, restart,
freeze (region of the current frame, shadow too), processing only when needed; the scene with
switch-in, Mega, Gigantamax and back, faint and a species without sheet; no orphan nodes.

`tests/run.sh test_battle_scene`. `tests/pokebw2/battle/scene_lib/t_scene_script_client.gd`
(`TSceneScriptClient`) plays a fixture: what one side received from Pokémon Showdown (protocol
lines already filtered for it, and its request JSON), stopping at each request until the scene
chooses, and records the choices. `t_scene_driver.gd` (`TSceneDriver`) produces a logged choice
through the menus' buttons. Fixtures in `tests/pokebw2/battle/fixtures/scene/`: the NoomEngine battle files
(`*.json`, setup and input log) and, generated from them by Showdown itself,
`*.scene.json` (`node tests/pokebw2/battle/scene_lib/make_scene_fixtures.js [pokemon-showdown dir]`).
`mech_dynamax_gen8` is the Alcremie G-Max battle run as `gen8customgame`, since gen 9 Showdown
does not offer Dynamax.

The test checks: no `@tool` and no `:=` in the scene scripts; the editor state (singles shown,
doubles saved hidden, every slot with sample sprite and HP box, touch-sized buttons); singles
(team preview, message order, exact and percent HP, tera toggle text, move name / type / PP, the HP
after a heal, badges, the whole battle replayed with every logged choice reproduced through the
menus, faints, forced switches, the win message, effect hooks); doubles (layout, target rules,
back between slots, `switch 4, pass`, `move 4 1 terastallize, move 2 2`, whole battle); mega,
Z-Move (Z names, moves without one disabled), Dynamax (G-Max and Max Move names), Tera in singles
and doubles; cancel, rejected choice, Run; mouse click, pad A / B / D-pad; timed playback (tweens
reach the exact HP); playing as p2; no orphan nodes after freeing every scene.
`tests/pokebw2/battle/scene_lib/capture_battle_scene.gd` renders screenshots (needs a display).

`tests/run.sh test_battle_partners_scene`: a partner-b scene on reduced requests (team preview with
one lead, menus only for slot b, `pass, switch 4`, the partner's Pokémon shown but disabled,
targeting the ally, the partner's forced switch opening nothing, the waiting texts, cancel and a
translated rejection); `bind_partners` order (a, then b, Cancel undoes b, a WAIT dropped for b's
forced switch); then with the real simulator a whole battle with one scene per partner (menus and
choices only for each scene's slot, waiting text, party menu mid-battle, same winner, no rejection)
and one with both partners in one scene; no orphan nodes. `scene_lib/capture_partners_battle.gd`
renders the partner views stacked (a on top) and the shared scene (needs a display).

### Hooks for other battles (wild battles)

- `TBattleScene.external_actions`: Bag and Run emit `bag_requested(slot)` / `run_requested(slot)`;
  the owner answers with `commit_action(choice)` or `reopen_command()`. `final_choices`: choice
  prefixes after which the wait panel offers no Cancel. `TBattleCommandMenu.confirm_run` off makes
  Run act at once.
- `TBattlePresenter.custom_events` (event type to an awaited player), `foe_name_key`,
  `foe_appear_key`, `foes_first` (the other side's switch-ins before this side's at the start) and
  `announce_end`.
- `TBattleEffects.throw_ball(slot, shakes, caught, ball_id)` and `clear_ball()`; the Ball's sheet
  is `effects/balls/<ball_id>.png` (`ball_sheets`).
- `TShowdownEngine` option `rules` (more Showdown rules, as "!Team Preview").

See `WILD_BATTLE.md`.

## Pending, to validate later

- **Dex names in the player's language**: move, species, ability and item names, and Showdown's
  `-message` texts, are shown in English as the simulator sends them. Planned: a module CSV
  (`pokebw2_dex.csv`, keys by Showdown id such as `MOVE_TORCHSONG`, columns `en,es`) read with
  `tr()`, falling back to the English name; Spanish names could be generated from NoomEngine's
  `data/text/*_es.json` (built from Pokémon Essentials' PBS). Not started: the user wants it
  validated first.
- **Game projects**: Pokémon game projects made from the template must register
  `pokebw2.csv`'s translations in their `project.godot` (today only the Tessera app does).

Sprite placement: Pikachu, Charizard, Lucario and Eevee are at the layout scale (not fitted)
and Charizard is taller than Pikachu in every slot; every slot of both layouts shows Pikachu, Charizard, Charizard-Mega-X, the
Gigantamax forms, Lucario, Lucario-Mega, Eevee and a placeholder; the used box over the whole
animation stays on screen, clear of foe HP boxes (5 %), near sprites cover foe sprites by at
most 8 % and each other by at most 12 %.
`tests/pokebw2/battle/scene_lib/capture_battle_scene.gd` and `capture_battle_sprites.gd` render
screenshots (need a display).
