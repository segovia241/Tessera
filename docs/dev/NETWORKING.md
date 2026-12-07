# Networking

`addons/tessera_runtime/net/` holds the multiplayer runtime: `net/transport/` (transports, signaling,
port mappers, invite codes, the loopback network) and `net/sync/` (session, world sync, codec). It is pure `RefCounted` code on top
of Godot's `MultiplayerPeer`; the only node is `TesseraNetwork` in `nodes/`, which wires it to a
`TesseraMap`. The binding model is in `docs/dev/ARCHITECTURE.md` (Multiplayer model); this file
describes how the code implements it.

## Files

| File | Class | Role |
|---|---|---|
| `sync/t_net_session.gd` | `TNetSession` | Connection lifecycle, handshake, player list, channels, keepalive |
| `sync/t_net_world_sync.gd` | `TNetWorldSync` | Step replication on channel 1: intents, validation, rollback, snapshots, rooms |
| `sync/t_net_codec.gd` | `TNetCodec` | Length-prefixed strings and base64url |
| `transport/t_net_transport.gd` | `TNetTransport` | Base of every transport |
| `transport/t_net_enet_transport.gd` | `TNetEnetTransport` | ENet over UDP, with UPnP |
| `transport/t_net_port_mapper.gd`, `transport/t_net_upnp_port_mapper.gd` | `TNetPortMapper`, `TNetUpnpPortMapper` | Router port forwarding behind a small interface (UPnP by default, fakes in tests) |
| `transport/t_net_webrtc_transport.gd` | `TNetWebRtcTransport` | WebRTC data channels, STUN / TURN |
| `transport/t_net_signaling.gd` | `TNetSignaling` | Base of every signaling provider for WebRTC |
| `transport/t_net_invite_signaling.gd` | `TNetInviteSignaling` | Manual signaling with invite codes |
| `transport/t_net_invite_code.gd` | `TNetInviteCode` | Invite code format |
| `transport/t_net_lan_beacon.gd` | `TNetLanBeacon` | Room search on the local network: UDP broadcast announcements, queries and answers, and the list of rooms heard |
| `transport/t_net_room_signaling.gd` | `TNetRoomSignaling` | Internet rooms with a short code: WebRTC offers and answers through public MQTT brokers, encrypted |
| `transport/t_net_mqtt_client.gd` | `TNetMqttClient` | Minimal MQTT 3.1.1 client over WebSocket (connect, subscribe, publish at QoS 0, ping) |
| `transport/t_net_loopback.gd`, `transport/t_net_loopback_peer.gd` | `TNetLoopback`, `TNetLoopbackPeer` | In-memory network with latency in ticks, for tests |
| `../nodes/tessera_network.gd` | `TesseraNetwork` | Scene node: host / join, remote player nodes |

Layers, bottom to top: a transport builds a `MultiplayerPeer`; `TNetSession` runs on any peer;
`TNetWorldSync` and module channels run on the session. Nothing above the transport knows which
transport is in use.

## Topology

Star topology. Peer 1 is the authority (the host, or a dedicated server). Clients only talk to peer
1: `SceneMultiplayer.server_relay` is off, `allow_object_decoding` is off, and no RPCs are used. All
traffic is raw byte packets sent with `SceneMultiplayer.send_bytes`; the first byte of every packet
is a channel id.

## Session lifecycle

`TNetSession` states: `IDLE`, `CONNECTING`, `ONLINE`. Call `poll()` once per 60 Hz tick; it advances
the session tick counter, polls the `SceneMultiplayer` and runs timeouts and pings.

1. **Host**: `host(peer, dedicated = false)` needs a peer whose unique id is 1. The session is
   `ONLINE` at once and emits `started`. A non-dedicated host lists itself as player 1.
2. **Join**: `join(peer)` enters `CONNECTING`. When the transport reports the connection,
   `SceneMultiplayer` starts authentication and the client sends its handshake.
3. **Handshake** (through `SceneMultiplayer.auth_callback`, before the peer counts as connected):
   - client → host: `u8 0x54, u16 PROTOCOL_VERSION, str8 game_id, str8 player_name, str8 appearance`;
   - host → client: `u8 0x54, u16 PROTOCOL_VERSION, str8 game_id, u8 result, u8 world_flags`.
   `world_flags` bit 0 (`WORLD_FLAG_PLAYERS_PASS_THROUGH`) is the host's
   `TNetSession.players_pass_through`; other bits are 0. A client stores it in its own
   `players_pass_through` before completing authentication; an `AUTH_OK` answer without the byte
   fails as `AUTH_MALFORMED`.
   `PROTOCOL_VERSION` is 5 (version 1 had no appearance; version 2 had no elevation in the state
   flags and 12-byte `MSG_REJECT` / `MSG_PLACE`; version 3 had 12-byte `MSG_STEP` /
   `MSG_ACTOR_STEP` and 9-byte snapshot NPC entries; version 4 had no `world_flags`).
   The host checks, in order: header, protocol version, game id, `accept_new_players`,
   `max_players` (pending joins count; a pending join whose handshake times out or fails is
   forgotten, freeing its slot). `AUTH_OK` completes authentication; any other result is
   sent back and the peer is disconnected `KICK_DELAY_TICKS` (30) ticks later, so the reason
   arrives first. The client double-checks version and game id in the host's answer and fails with
   the key `reason_key(result)` (`NET_REASON_VERSION`, `NET_REASON_GAME`, `NET_REASON_FULL`,
   `NET_REASON_MALFORMED`, `NET_REASON_CLOSED`, else `NET_REASON_REJECTED`); `reason_text(result)`
   is its translation ("protocol version mismatch", "different game", ...). Only the result code
   travels; each peer translates it.
4. **Online**: the host sends the newcomer `MSG_PEER_LIST`, tells everyone else `MSG_PEER_JOINED`
   and emits `player_joined`. The client emits `started` when `connected_to_server` fires.
5. **Keepalive**: every `ping_interval_ticks` (60) the host pings each client and each client
   pings the host (`[0, 4]`, 2 bytes, unreliable). Any packet refreshes the sender's last-heard tick.
6. **Timeouts**: `connect_timeout_ticks` (600) while connecting (also the auth timeout, in
   seconds = ticks / 60); `peer_timeout_ticks` (600) of silence drops a client on the host
   (`MSG_PEER_LEFT` to the others, `player_left`) or ends the session on a client
   ("connection lost").
7. **End**: `leave(reason = REASON_LEFT)` closes the peer. Reasons are `runtime.csv` keys
   (`REASON_LEFT`, `REASON_HOST_DISCONNECTED`, `REASON_CONNECTION_LOST`, `REASON_COULD_NOT_CONNECT`,
   `REASON_CONNECTION_TIMED_OUT`, `REASON_HANDSHAKE_TIMED_OUT` or a handshake key). The key is kept
   in `last_reason` and the signal carries its translation: a session that was online emits
   `ended(text)` ("left", "host disconnected", "connection lost"); one that never got online emits
   `failed(text)` ("could not connect", "connection timed out", "handshake timed out", or a
   handshake reason). A reason that is not a key passes through unchanged. Endings that happen
   inside `SceneMultiplayer.poll()` are deferred to the end of `poll()`.

### Player identity

Every player has a display name (`player_name`) and an appearance (`player_appearance`, a
`res://` sprite sheet path; empty means "use the default"). Both are sanitized where they are
produced and again on every peer that receives them, since the host relays what clients claim:

- `TNetSession.sanitize_name(text, fallback = "Player")` removes C0/C1 control characters, zero-width
  and bidi control characters (U+200B..U+200F, U+2028..U+202E, U+2060..U+206F, U+FEFF), strips the
  edges and cuts to `NAME_MAX_LENGTH` (24) characters. An empty result becomes the fallback
  (`"Player <peer id>"` for remote players).
- `TNetSession.sanitize_appearance(path)` keeps the path only if it starts with `res://`, is at most
  `APPEARANCE_MAX_LENGTH` (200) characters, names a file, and has no `..`, backslash or hidden
  character; anything else becomes `""`.

The host stores them from the handshake, sends them in `MSG_PEER_LIST` / `MSG_PEER_JOINED`, and
everyone reads them with `player_name_of(peer)` / `appearance_of(peer)` (the local player's own
values included). They are fixed for the session.

Counters `packets_sent`, `packets_received`, `bytes_sent`, `bytes_received` count channel payloads
(transport headers excluded).

## Channels

| Id | Owner |
|---|---|
| 0 | `TNetSession` (handshake follow-up, player list, pings) |
| 1 | `TNetWorldSync` |
| 2 | `TNetFollowers` (the followers each player has, `docs/dev/FOLLOWERS.md`) |
| 3..31 | reserved for the runtime |
| 32..255 | modules (`CHANNEL_CUSTOM_START = 32`) |

`register_channel(id, handler)` binds `handler(from_peer: int, packet: PackedByteArray)`; the
packet includes the channel byte. One owner per id (`ERR_ALREADY_EXISTS`), channel 0 is refused.
Send with `send(peer, packet, reliable = true)`, `send_to_authority(packet)` or, on the host,
`broadcast(packet, exclude = 0)`. Since clients only reach the host, a module that needs
client-to-client messages relays them on the host. Modules (trades, battles) add channels; they
never change channel 1.

Session messages on channel 0 (host → client):

| Message | Layout |
|---|---|
| `MSG_PEER_LIST` (1) | `0, 1, u16 count, count × (u32 peer, str8 name, str8 appearance)` |
| `MSG_PEER_JOINED` (2) | `0, 2, u32 peer, str8 name, str8 appearance` |
| `MSG_PEER_LEFT` (3) | `0, 3, u32 peer` (6 bytes) |
| `MSG_PING` (4) | `0, 4` (2 bytes, both directions) |

## Message flow

Every peer runs the same `TWorld`. `TWorld.step_started` fires for every motion, turns and bumps
included, so replicating that signal replicates everything an actor does.

### Client step

1. The local `TPlayerController` checks the move on the client's own world and starts it at once:
   no input lag.
2. `step_started` for the local actor sends `MSG_INTENT` (13 bytes) to the authority with the
   client's epoch, a sequence number, the world frame (informational), the origin cell, the
   direction and the motion id.
3. The authority queues intents as they arrive and processes them in `pre_tick()`, before its
   worlds tick, sorted by peer id and then arrival order. Two players claiming the same cell in the
   same tick: the lower peer id wins when players block each other; with `players_pass_through`
   both get it (see Players passing through).
4. Validation of one intent:
   - a stale epoch (sent before the client learned of a rollback) is dropped silently;
   - the origin must be the actor's authoritative cell (its destination if a motion is in
     progress), otherwise reject with `TCollision.BLOCKED`;
   - the motion id must be in `player_speeds` (default walk slow, walk, run, fast, jump far, hop
     and the in-place turn and bump motions), otherwise reject with `TCollision.BLOCKED`; games
     whose players use other motions (a bike on `FASTER`) add them there;
   - an in-place motion still running (turn, bump) is cancelled; a moving step is never cut short:
     the intent is held and retried at the next `pre_tick()` until the step ends, keeping the
     peer's order. Network jitter or bursts therefore cost a few frames of delay, and a client that
     sends intents early gains nothing. At most `max_held_intents` (4) wait per peer; more in one
     batch are rejected with `TCollision.BUSY`;
   - then `TWorld.check_step(actor, dir, speed)` runs on the authority's world, the same rules as
     NPCs. Non-zero flags reject.
5. **Accepted**: `force_step` on the authority. Its `step_started` broadcasts `MSG_STEP` (13 bytes)
   to every other player in that room. Receivers apply it with `force_step` after placing the
   actor on the origin cell if it is elsewhere (taking swimming and, on a multi-level origin, the
   elevation from the message's state flags); `force_step` completes a motion still in progress,
   so peers that lag behind converge.
6. **Rejected**: when `check_step` refused the step, the authority first plays the bump the player
   would have played offline (`TWorld.bump`, `IN_PLACE_SLOW`, facing the refused direction), which
   the others receive as an in-place `MSG_STEP`. Then it bumps the peer's epoch and sends
   `MSG_REJECT` (13 bytes) with the new epoch, the sequence number, the authoritative cell, facing,
   the collision flags and the state flags. The client places its actor there (`place_actor`,
   rollback), restores swimming and the bridge elevation from the state flags and emits
   `local_rejected(cell, flags)`.
   Intents already in flight carry the old epoch and are ignored, so one reject undoes a whole run
   of optimistic steps. The other players never saw the rejected steps.

The host's own player and NPCs step on the authority's world directly; their `step_started` is
broadcast as `MSG_STEP` (owner = peer 1) and `MSG_ACTOR_STEP` (NPCs, by actor id). With
`replicate_npcs` (default on) clients pause their NPC controllers and follow the authority; NPC ids
match because every peer builds the same map scene. Turning it off lets each peer run its own NPCs
(deterministic only while nobody disturbs them).

Turns that do not go through a step (`TWorld.face`, used by NPC look-around, rotate, blocked
wander and routes, and by game scripts) emit only `TWorld.turned`. Every room listens to it too and
broadcasts `MSG_FACE` (8 bytes, player by peer or actor by id, the new facing) to the room except
the owner; clients apply it with `TWorld.face`. A client's own `TWorld.face` on its local player
(from game scripts) sends `MSG_TURN` (4 bytes: epoch, direction) to the authority. Turns go
through the same queue as step intents, so their order is kept: a stale epoch is dropped, a turn
that arrives while the player is in a moving step is held until the step ends, and then the
authority calls `TWorld.face`, whose `turned` is rebroadcast as `MSG_FACE`. Turns are never
rejected.

### Talks

The authority runs every talk to an NPC on its own world, so the NPC's pause and turn are the same
for everybody (B2W2 has no shared world to copy; see `docs/dev/CORE.md`, Talk sessions). With
`replicate_npcs` on, a client's local world gets `TTalk.set_remote(...)` in `set_local`: a local
`TTalk.begin` locks the player at once and sends `MSG_TALK` (8 bytes: epoch, op 1 begin, the
target's actor id) instead of pausing or turning anything. The request goes through the intent
queue, so it is ordered after the player's earlier steps and turns (the epoch is not checked; a
talk is validated by position); while the player is in a moving step it is held like a turn, and
a begin held past `max_held_intents` is refused. The authority accepts it when the target is not a
player and `in_talk_reach(world, player, target)`: `find_interaction_target` finds it from the
player's authoritative cell and facing (counters included), or the target still covers the
interaction cell (its previous cell while leaving it, a tolerance for latency). It then calls
`TTalk.begin(player, target, peer)` on the room's world. Every world the sync runs has
`pause_all = false`, so only the target's controller pauses; the session waits for the target's
step, turns it with `TWorld.face` (broadcast as `MSG_FACE` to the whole room, the talker included)
and emits `started`, which sends `MSG_TALK_STATE` (7 bytes: state 1 ready, the actor id) to the
talker; the client's `confirm` fires its `started`. A refused begin, or a peer session the
authority ends itself (the target or the room's world removed), sends state 0, and the client
`refuse`s its session (it ends with `refused` set). `TTalk.end` on the client sends `MSG_TALK` with
op 0; the authority ends the peer's session without answering. A player leaving ends its sessions
(its actor leaves the world). The host's own talks run locally on its world, with only the target
paused while online; `TesseraMap` shows only sessions with `peer == 0`, so the host never sees the
other players' talks. When the session stops, each world gets its own `pause_all` back and a
client's talk still open runs locally again (the target pauses on the client's own world).

Two players talking to the same NPC both get a session: the NPC turns toward the latest talker
once that talk is ready and stays paused until the last talk ends (the pause is reference
counted). Talks are never rejected for being busy.

`teleport_actor(actor, cell, facing)` (authority only) moves any actor and sends `MSG_PLACE`; when
the actor is a client's player, that client also gets a reject with flags 0 so its epoch moves on.

### Entering a map and late join

When the session starts (and whenever the local player changes map), a client calls
`set_local(world, map_id, actor)`: it pauses its own controller, bumps a serial and sends
`MSG_ENTER` (cell, facing, footprint, swimming flag, map id). Until the matching snapshot arrives
`is_waiting_snapshot()` is true and every other world message is ignored.

The authority ignores an `MSG_ENTER` shorter than its fixed 12 bytes or whose map id is cut. It
finds or creates the room for that map id and moves the player out of its previous room
(`MSG_LEAVE` there). Entering the room the player is already in again changes nothing on the
authority (no teleport, no swimming change): it only bumps the epoch and resends the snapshot.
Otherwise it spawns the actor at the nearest free cell within `spawn_search_radius` (8) of the
requested one, with `_find_free`. A cell is free when the actor could legally stand on it with its
whole footprint: inside the map, not blocked, not a ledge or counter, not water unless the client
says it swims (a bridge over water, elevation 15, is fine), no elevation mismatch on the anchor
with the reference level (the requested cell's elevation, or the claimed elevation when that cell
is a bridge), no solid occupant and not the landing a solid far jump still reserves
(`TWorld.jumper_landing_at`, any actor). With `players_pass_through` the search first looks for a
cell with no player either; only when the radius has none does a second pass accept cells whose
solid occupants are all players, so players share a cell only as a last resort. Moving players
to a fresh world when the host changes map (`_adopt_world`) uses the same search. It spawns
with the host player's footprint (on a dedicated server the claimed footprint
clamped to `MAX_PLAYER_SIZE`, 4x4) and swimming only if the client says so and the spawn cell is
water. When no cell in that radius is free and inside the map, the client gets `MSG_REFUSE` with
`REFUSE_NO_SPACE`.

Entry points stop a client from arriving anywhere it likes on a map change.
`set_entry_points(map_id, cells)` (or `entry_points[map_id]`) declares where players may arrive on
that map. When a player that already entered some map in this session enters another one that has
entry points, the requested cell is kept only if it lies within `entry_radius` (0, Chebyshev
distance) of an entry point; otherwise the player is moved to the nearest entry point. Then the
usual free-cell search runs. Maps without entry points trust the requested cell, as before. The
first entry after joining is trusted too (the joiner's own copy of the map placed it), unless
`restrict_join_entry` is on. `TesseraNetwork` fills `entry_points` from markers: every `Node2D` in
the group `tessera_entry` (`TesseraNetwork.ENTRY_GROUP`) inside a map scene, for its own map when
the session starts and for every map `load_map_world` builds. A marker's cell is the one holding
its position, with the same rule as characters (`floor(x / tile)`, `floor((y - 1) / tile)`), so a
marker snapped like a character sits on its tile. Put one on the arrival tile of every warp or
door that leads into the map; `entry_cells(map)` lists them. Then the authority bumps the epoch and answers with `MSG_SNAPSHOT`:
the client's authoritative cell and facing, every other player in the room, and the cell and facing
of every non-player actor. The others in the room get `MSG_SPAWN`. The client drops stale remote
actors, places itself, spawns the remote players, places the NPCs, pauses their controllers and
resumes its own. A late joiner therefore sees players and NPCs exactly where the authority has them.

If the authority cannot get a world for the map id (`map_loader` returns null or is unset), it
answers `MSG_REFUSE` with the client's serial and `REFUSE_UNKNOWN_MAP`, spawns nothing and opens no
room. As a safety net, a client still waiting `snapshot_timeout_ticks` (600, 0 disables it) after
`MSG_ENTER` gives up on its own. Either way the client stops waiting, unpauses its player,
disconnects from the world it tried to enter (`local_world()` becomes null, later world messages
are ignored) and emits `enter_failed(map_id, reason)` with translated text: the key
`refuse_key(code)` (`NET_REFUSE_UNKNOWN_MAP`, `NET_REFUSE_NO_SPACE`, `NET_REFUSE_MAP`, formatted with
`{map}`: "the host does not have the map res://maps/cave.tscn") or `NET_REASON_NO_MAP_STATE` ("the
host did not send the map state in time"). The key is kept in `last_enter_failure`. The
session itself stays online; `set_local` can try another map. `TesseraNetwork` turns
`enter_failed` into `session_failed(reason)` (see below). A refusal or snapshot with an old serial
is ignored.

### Rooms

The authority keeps one `Room` per map id that has players: its `TWorld`, the player actors by peer
and the owner of each actor id. The host's own map is the local room and is ticked by the game
loop. Other rooms are built with `map_loader: Callable(map_id) -> TWorld` and ticked in
`pre_tick()`. A room closes when its last player leaves (never the local one). A closed room is
kept idle (not ticked) for `room_keep_ticks` (1800) and reused if someone enters that map again, so
players going back and forth do not make the host rebuild the map each time; at most
`max_idle_rooms` (4) are kept, the oldest is dropped first (`idle_room_ids()` lists them). When the host
itself changes map, its old room gets a fresh world from `map_loader` if players remain there,
and those players get new snapshots. Players on different maps never block each other. A client
whose map id the authority cannot load is refused (see above); give the map loader every map a
client can enter.

### Separate games: other players are ghosts

`TesseraNetwork.separate_games` (on by default) sets `TNetWorldSync.replicate_npcs = false` and
`ghost_players = true` when a session is prepared. Each game then runs its own characters (NPC
controllers are not paused, no `MSG_ACTOR_STEP`, no NPCs in snapshots, talks stay local: no
`TTalk.set_remote`), and every other player is a ghost (`TActor.ghost`): `TWorld.passes_through`
lets a ghost through any actor and any actor through a ghost, so on the authority a client's step
is checked against the map and the landing rules only, and on each game the other players never
block its characters, scripted movements or trainers (`TBw2Trainers.sees` ignores ghosts). Only
the local player of each world is not a ghost; `_cell_free` still keeps a joining ghost off
another player's cell but ignores the characters. The pokebw2 follow mode makes the follower a
ghost in its own world too (`TBw2LinkFollow`). With `separate_games` off everything works as below
(a shared world: the host moves the characters and runs every talk).

### Players passing through

`TNetSession.players_pass_through` (default true) is the host's choice; `TesseraNetwork` fills it
before hosting or joining from `configured_players_pass_through()` (its `players_pass_through_mode`,
or the project setting `tessera/multiplayer/players_pass_through`), and a client overwrites it with
the host's `world_flags`. `TNetWorldSync` writes it into every world it runs: each room world on the
authority when the room is attached (local room included), the client's local world in `set_local`.
The local world's own value is saved and restored when the session stops, the client gives up
entering, or the host leaves that room, so each peer goes back to its project setting offline.
`set_local` marks the local actor `is_player`, and every player actor the sync creates (spawns,
snapshots, `MSG_SPAWN`, rooms moved to a fresh world) is `is_player` too, so prediction on the
client and validation with `check_step` on the authority use the same rule: two players stepping
onto one cell in the same tick are both accepted, head-on swaps pass, and nobody is bumped or
rolled back; NPCs still block players and players still block NPCs on every peer. A player
leaving, timing out or being rolled back only removes its own actor from the occupancy, so a player
it was stacked with stays listed on every peer.

Remote player nodes are kept in peer id order among their siblings (`_on_player_spawned` moves the
new node before the first remote node with a higher id). Godot's y-sort breaks ties by child index,
so players sharing a cell (same y) always draw in the same order on a peer; name tags stack (see
`docs/dev/UI.md`, TesseraNameTags).

### Leaving

When a client leaves or times out, the host removes its actor (its cell and step destination are
freed at once) and sends `MSG_LEAVE`. When the session ends, `TNetWorldSync` despawns every remote
actor and resumes paused controllers: each peer keeps playing alone.

## World messages (channel 1)

Little-endian, offsets in bytes. Every message starts with `1, type`. Fixed-size messages are written
into buffers allocated once in `TNetWorldSync._init`, so steady-state play allocates nothing.

| Type | Dir | Size | Layout after `1, type` |
|---|---|---|---|
| `MSG_ENTER` (1) | C→A | 12 + map id | `u8 serial, s16 x, s16 y, u8 facing, u8 size_x, u8 size_y, u8 flags, str8 map_id` |
| `MSG_INTENT` (2) | C→A | 13 | `u8 epoch, u16 seq, u16 frame, s16 from_x, s16 from_y, u8 dir, u8 speed` |
| `MSG_SNAPSHOT` (3) | A→C | 14 + 12 P + 10 N | `u8 serial, u8 epoch, s16 x, s16 y, u8 facing, u8 flags, u16 P, P × (u32 peer, s16 x, s16 y, u8 facing, u8 size_x, u8 size_y, u8 flags), u16 N, N × (u32 actor_id, s16 x, s16 y, u8 facing, u8 flags)` |
| `MSG_SPAWN` (4) | A→C | 14 | `u32 peer, s16 x, s16 y, u8 facing, u8 size_x, u8 size_y, u8 flags` |
| `MSG_STEP` (5) | A→C | 13 | `u32 peer, s16 from_x, s16 from_y, u8 dir, u8 speed, u8 flags` |
| `MSG_ACTOR_STEP` (6) | A→C | 13 | `u32 actor_id, s16 from_x, s16 from_y, u8 dir, u8 speed, u8 flags` |
| `MSG_REJECT` (7) | A→C | 13 | `u8 epoch, u16 seq, s16 x, s16 y, u8 facing, u16 collision, u8 flags` |
| `MSG_LEAVE` (8) | A→C | 6 | `u32 peer` |
| `MSG_PLACE` (9) | A→C | 13 | `u8 kind (0 player, 1 actor), u32 id, s16 x, s16 y, u8 facing, u8 flags` |
| `MSG_REFUSE` (10) | A→C | 4 | `u8 serial, u8 reason (1 unknown map, 2 no free cell)` |
| `MSG_FACE` (11) | A→C | 8 | `u8 kind (0 player, 1 actor), u32 id, u8 facing` |
| `MSG_TURN` (12) | C→A | 4 | `u8 epoch, u8 dir` |
| `MSG_TALK` (13) | C→A | 8 | `u8 epoch, u8 op (0 end, 1 begin), u32 actor_id` |
| `MSG_TALK_STATE` (14) | A→C | 7 | `u8 state (0 refused or ended, 1 ready), u32 actor_id` |

`flags` are the state flags (`TNetWorldSync.state_flags(actor)`): bit 0 is swimming, bits 4..7 the
actor's elevation. A receiver takes the elevation only when the actor stands on a multi-level
(bridge) cell, the only place where it cannot be derived from the map, so a late joiner sees a
player or NPC on top of (or under) a bridge at the same elevation as the authority. The flags of
`MSG_STEP` / `MSG_ACTOR_STEP` are taken when `step_started` fires; on a multi-level origin the
elevation is still the origin's then, which is the only case a receiver uses it (placing a
lagging actor back on the origin). `MSG_ENTER` sends the same
flags; the authority keeps the claimed elevation only when the player spawns on the requested
multi-level cell. `dir` is a `TDir`, `speed` a `TMotion` id. `str8` is a one-byte length
and UTF-8 bytes (cut at 255), `str16` the same with a `u16` length (`TNetCodec`).

Bandwidth: a walking player sends one 13-byte intent per tile (16 frames at walking speed, 8
running), plus a 2-byte ping per second while idle. Each accepted step costs 13 bytes per other
player in the room. ENet adds its own headers and range-coder compression.

## Transports

`TNetTransport` is the interface:

| Member | Meaning |
|---|---|
| `peer: MultiplayerPeer` | the peer to give to `TNetSession.host` / `join`, once created |
| `status: String`, `status_changed(text)` | translated progress and errors |
| `status_key: String`, `set_status_key(key, args = {})` | the `runtime.csv` key of `status` (empty for free text); sets `status` to the formatted translation |
| `peer_created(peer)` | emitted when `peer` exists (synchronously for ENet, after the invite exchange for a WebRTC joiner) |
| `kind() -> StringName` | `&"enet"`, `&"webrtc"` |
| `is_available()`, `unavailable_reason()` | false and a reason when the platform lacks support |
| `poll()` | once per tick; the session polls the peer itself, transports poll what the peer does not |
| `close()` | closes the peer and releases resources |

`TNetLoopback` is not a transport but a hub that creates `TNetLoopbackPeer`s (a
`MultiplayerPeerExtension`) with a latency in ticks; tests call `advance()` once per tick.
`set_jitter(ticks, seed)` adds a seeded random delay of 0..ticks to every packet, never reordering
the packets (or the disconnect) between two peers, like an ordered reliable channel.

### ENet

`TNetEnetTransport.host(port = 47800, max_clients = 16, bind_address = "*")` and
`join(address, port = 47800)`. `parse_address` accepts `host`, `host:port`, `[ipv6]` and
`[ipv6]:port`. Both ends enable the range coder and set each peer's ENet timeout to
`peer_timeout_ms` (10 s). `local_addresses()` (static) lists the machine's IPv4 LAN addresses for
the host to show.

UPnP, when `use_upnp` is true (default), starts after hosting on a background thread. The router is
reached through `TNetPortMapper`, whose blocking methods run on that thread:

| Method | Meaning |
|---|---|
| `discover(timeout_ms) -> int` | `FOUND`, `NO_ROUTER` or `NOT_ALLOWED` (a device answered but is not a usable gateway) |
| `add_mapping(port, description) -> bool` | forward the UDP port to this machine |
| `external_address() -> String` | the router's public address |
| `delete_mapping(port)` | remove the forward |

`TNetUpnpPortMapper` (default) wraps Godot's `UPNP`: `discover(upnp_timeout_ms = 2000, 2,
"InternetGatewayDevice")`, `add_port_mapping`, `query_external_address`, `delete_port_mapping`. Set
`port_mapper` (on the transport, or on `TesseraNetwork` before `host_enet`) to inject another one;
the tests use a fake.

Each attempt has a generation number. The worker pushes its result into a mutex-guarded list and
`poll()` (once per tick) applies it on the main thread: `upnp_finished(mapped, public_address,
message)` and `status`. Outcomes: mapped ("UDP port N open; players join IP:N"), mapped behind
carrier-grade NAT (a private external address, 10/8, 172.16/12, 192.168/16, 100.64/10, 127/8: the
port is open on the router but internet players still cannot reach it), refused by the router, no
router, router without UPnP, and timed out: if no result arrives within `upnp_deadline_ms` (15 s)
`poll()` reports failure ("did not answer in time") at once and the attempt is abandoned. A result
from an abandoned or closed attempt is never reported; if it had mapped the port, the mapping is
deleted (by the worker itself, or on a cleanup thread). `close()` abandons a running attempt and
deletes an active mapping on a cleanup thread; `background_work_pending()` is true until those
threads are joined by `poll()`. Freeing the transport waits for its threads. A closed transport is
not polled any more and its running thread keeps it alive, so transports with a thread still running
are kept in a static list and the game waits for them when it closes (`_finish_all`, on the root's
`tree_exiting`): closing right after opening a room takes up to the UPnP timeout longer, instead of
Godot destroying a running thread. Set `use_upnp = false`
to skip UPnP (most tests do).

### Room search on the local network

`TNetLanBeacon` lets a game list the rooms open on the same Wi-Fi without anyone typing an
address. It works both ways, so a room is found when either side can receive broadcasts (some
phones and networks drop them):

- A `TesseraNetwork` that hosts with ENet and has `announce_on_lan` on (the default) calls
  `announce` every physics tick from `_announce`. At most once a second (`ANNOUNCE_INTERVAL_MS`)
  it broadcasts to port 47801 (`PORT`) `TSRLAN1` followed by JSON
  `{"g": game id, "r": room id, "n": host name, "p": players, "m": max players, "port": ENet port}`;
  and it answers at once, to the sender only, every query (`TSRQRY1` + game id) that arrives on
  port 47802 (`QUERY_PORT`).
- A game looking for rooms calls `listen(game_id)` and `poll()` every frame. It binds 47801 to hear
  the announcements; when another copy on the same computer has it, it binds any free port and
  finds rooms through the answers alone (`hears_announcements`). Once a second
  (`QUERY_INTERVAL_MS`) it broadcasts a query to 47802 from that socket, so answers come back to it.

Packets go to 255.255.255.255, to each local network's broadcast address (the local address with
its last number at 255, as home networks are /24) and to 127.0.0.1. The room id is made when the
session is prepared (`_prepare_session`) and kept in a static while it goes across maps; the sockets
belong to the node and are closed in `_exit_tree`. A finder ignores rooms of another game id,
identifies a room by its room id, keeps the network address over 127.0.0.1 when heard both ways,
and forgets it after `ROOM_TIMEOUT_MS` (3.5 s) of silence; `rooms_changed` fires when the list or a
room's numbers change.

`lan_address()` on the node gives the address to show to others: the first private IPv4 address
(192.168/16, 10/8, 172.16/12), before a VPN's or a carrier's.

Broadcasts do not cross routers, and some networks (guest Wi-Fi, some phone hotspots) drop them:
joining by address still works there.

### Internet rooms with a short code

`TesseraNetwork.host_room()` / `join_room(code)` use WebRTC (`TNetWebRtcTransport`) with
`TNetRoomSignaling` instead of invite codes typed by hand: the offer and the answer travel through
public MQTT brokers (`DEFAULT_BROKERS`: EMQX, HiveMQ and Mosquitto, over `wss://`, all at once so
one being down does not matter), as the Trystero library does for web games. Nostr relays were
looked at too but need every message signed with Schnorr on secp256k1, which Godot does not have.

1. The host makes a code of 6 characters from `ALPHABET` (no 0/O nor 1/I) and subscribes to
   `tessera/<24 hex of SHA-256("topic|game|code")>/h`.
2. A guest subscribes to `<base>/g/<random token>` and publishes a hello (`k: h`, its token) on the
   host topic every 1.5 s until the offer comes.
3. On a new token the host emits `guest_arrived`; the network calls `invite()` and `bind_peer` so
   the offer (`k: b`, the blob as a `TNetInviteCode`) goes to that guest's topic. The answer comes
   back on the host topic and is applied as usual.

Every message is JSON with a random id (`n`, to drop the copies each broker delivers), encrypted
with AES-256-CBC (key SHA-256 of "tessera-room|game|code", random IV first, PKCS#7 padding): the
brokers see only noise and other games or codes ignore it. `TNetMqttClient` speaks MQTT 3.1.1 over
`WebSocketPeer` (subprotocol `mqtt`): CONNECT with a clean session, SUBSCRIBE and PUBLISH at QoS 0,
PINGREQ every 30 s, packets reassembled across frames. A guest whose room does not answer within
`room_search_seconds` (20) fails with `NET_ROOM_NOT_FOUND`. Measured from this computer: the
brokers accept the connection in 1.2-2.1 s, and a guest is in the room about 2.6 s after typing
the code. The brokers are public test services with no guarantee; a server of our own can replace
them by writing another `TNetSignaling`, with no change to the screens.

A player who joins with a hand-made invite code waits `invite_wait_seconds` (300) instead of the
session's 10 s, since the answer goes back through a chat.
### WebRTC

`TNetWebRtcTransport` uses `WebRTCMultiplayerPeer`. `is_supported()` is true on web exports and
when the `webrtc-native` GDExtension registered `WebRTCLibPeerConnection`; otherwise
`is_available()` is false, `unavailable_reason()` explains it, and `host()` / `join()` return
`ERR_UNAVAILABLE` without creating any WebRTC object. Tessera does not ship the extension.

On a device without an internet IPv6 address (`has_global_ipv6`: none in 2000::/3), `host()` and
`join()` start looking up the STUN servers' IPv4 addresses (`IP.resolve_hostname_queue_item`), and
`ice_configuration()` gives ICE those addresses once known (`stun_urls`). Given the names, ICE also
tried their IPv6 addresses and libjuice logged "Send failed, errno=101" (network unreachable) on
every connection before going on over IPv4; a real failure (no server answers, a network that
blocks the link) still shows as before. When the other side closes its connection at once (a
session's `leave` closes the peer), the library may log "SCTP reset stream ... failed, errno=2" on the
side that stays: its channel's polite close reaches a peer already gone. It is harmless and left as
is: closing in two steps would delay every session's end.

#### Adding webrtc-native to a game

A module's project template with `webrtc: true` (Kuronia's) does it when the project is made:
`TModuleRegistry.project_templates` adds `TProjectService.WEBRTC_SOURCE` (`res://addons/webrtc_native`,
put in the repository by `tools/build/fetch_webrtc_native.sh`, ignored by git) to the template's
overlays, and `TProjectService.register_extensions` writes `.godot/extension_list.cfg`, so the game
loads it without being opened in the editor first. Without the plugin in the repository the project
is made without it. `tools/build/build_bundles.gd` packs every overlay, so an exported app with the
plugin fetched carries it in `app/bundles` (about 88 MB, every platform's library). By hand:

1. Download the official `webrtc-native` release (tested with 1.2.2-stable, the
   `godot-extension-webrtc` archive) from the godot-webrtc-native GitHub releases or the Asset
   Library, and copy its `webrtc_native/` folder (the one holding `webrtc_native.gdextension` and
   `lib/`) to the game's `addons/webrtc_native/`. Library paths inside the `.gdextension` file are
   relative, so another folder under `res://` also works.
2. Open the project in the Godot editor once (or run `godot --headless --path game --import`): the
   editor registers the extension in `.godot/extension_list.cfg`.
3. Exports include GDExtension libraries automatically: the exporter copies the library matching
   each preset's platform and architecture (`linux.release.x86_64`, `android.release.arm64`,
   `windows.release.x86_64`, `macos.release`, `ios.release.arm64`, ...). Export templates must be
   the release ones for release builds. Do not exclude `addons/webrtc_native/` in the export
   filters. Web exports skip it (`exclude_tags = ["web"]`) and use the browser's WebRTC.
4. On Android the INTERNET permission is needed (it is for any multiplayer).

`TNetWebRtcTransport.is_supported()` then returns true and the invite code flow works.

ICE servers: `stun_servers` (Google and Cloudflare public STUN by default) plus
`add_turn_server(url, username, credential)`; `ice_configuration()` builds the dictionary.

Flow (ICE is not trickled: candidates are gathered and sent together with the description):

1. Host: `host()` creates the server peer. `invite()` picks a random peer id (2..2^31-1), creates
   a connection and an offer, and returns the id. When gathering completes (or after
   `gather_timeout_ticks` = 300 ticks) the transport sends the blob
   `{type, peer_id, game, sdp, candidates}` through its signaling provider. One invite per player.
2. Joiner: `join()` only waits. When the offer blob arrives it creates a client peer with the
   offered id, sets the remote description and candidates, emits `peer_created`, and after its own
   gathering sends the answer blob back through signaling.
3. Host: the answer blob is matched to the open invite by peer id and applied. The data channels
   open and `TNetSession` takes over (handshake and so on, as with ENet).

Blobs with a different `game` id, an answer on the joiner, an offer on the host, or an answer for
no open invite are refused with a status message. A failed or closed connection removes the
invite.

### Invite codes

`TNetInviteCode.encode(blob)` / `decode(code)`:

```
code   = "T1." + base64url_no_padding(packed)
packed = u32 raw_size, u32 fnv1a32(compressed), compressed
compressed = deflate(raw)
raw    = u8 kind (1 offer, 2 answer), u32 peer_id, str8 game, str16 sdp,
         u8 count, count × (str8 mid, u16 index, str16 candidate)
```

`decode` finds the prefix anywhere in the text, ignores spaces and line breaks (chat apps wrap
long text), rejects any other character, checks the size limit (64 KiB raw), the checksum and the
exact decompressed size, and parses defensively. It returns an empty `Dictionary` for anything
invalid, without printing errors. Measured with webrtc-native 1.2.2 between two peers on one
machine with host candidates only (no STUN), an invite code is about 625-635 characters and an
answer code about 625-630; each STUN (server reflexive) candidate adds roughly 60-80 more, so
expect about 700-800 over the internet. SDP is mostly random fingerprints and keys, so compression
saves little.

### Signaling

`TNetSignaling` moves blobs between the two ends: `send(peer_id, blob)`, `received(blob)`,
`status_changed(text)`, `poll()` (called by the transport every tick) and `close()`.
`TNetInviteSignaling` turns `send` into `code_ready(peer_id, code)` (`last_code` keeps the latest)
and `submit(code)` into `received`, returning `ERR_INVALID_DATA` for a bad code.

## Future servers

Nothing above the transport changes when servers arrive:

- **Matchmaking / signaling server**: a `TNetSignaling` subclass that sends blobs over a WebSocket
  to the other end (keyed by a short room code or a lobby entry) and emits `received` for incoming
  ones. Install it with `TNetWebRtcTransport.new(provider)` or `set_signaling(provider)`; the
  transport already polls it. Lobby listing is the server's business; the result is still one
  offer / answer pair per player.
- **TURN relay** for strict NATs: `add_turn_server` before `host()` / `join()`. Credentials would
  come from the matchmaking server.
- **Relay or dedicated server transport**: a `TNetTransport` subclass that builds any
  `MultiplayerPeer` (for example `WebSocketMultiplayerPeer` to a relay). A dedicated server hosts
  with `TNetSession.host(peer, true)`: it has no player, keeps one room per map through
  `map_loader`, and validates everything.

## Game integration: `TesseraNetwork`

`addons/tessera_runtime/nodes/tessera_network.gd`, placed in the map scene (the template's
`maps/start_map.tscn` has one named `Network`). It owns one `TNetSession`, one `TNetWorldSync` and the
current transport, and sets `process_physics_priority = -1` so that every physics tick runs, in
order: `transport.poll()`, `session.poll()`, `sync.pre_tick()`, then the map's own tick.

Exported: `map` (default: closest `TesseraMap` ancestor), `player` (default: the map's first
`TesseraPlayer`), `game_id` (default: the project name), `player_name`, `player_appearance` (a `res://` sprite sheet
path; empty uses the others' fallback), `max_players`, `port`, `use_upnp`, `remote_sheet`
(fallback sheet for remote players; default: the local player's sheet),
`players_pass_through_mode` (`PassThrough.PROJECT_SETTING`, `ON`, `OFF`; what this peer uses when
it hosts), `command_line`. Plain
property `port_mapper` replaces the UPnP mapper for `host_enet`.

API for the app or game UI:

| Call | Effect |
|---|---|
| `host_enet(port = -1) -> Error` | host with ENet (UPnP if `use_upnp`) |
| `join_enet(address) -> Error` | join `address` or `address:port` |
| `host_webrtc() -> Error`, `create_invite() -> int` | host with WebRTC, make one invite per player |
| `join_webrtc() -> Error`, `submit_code(code) -> Error` | paste a code (the joiner pastes the invite, the host pastes each answer) |
| `webrtc_available() -> bool` | false without `webrtc-native` |
| `start_with_peer(peer, hosting) -> Error` | any other `MultiplayerPeer` (loopback, relay) |
| `leave(reason = TNetSession.REASON_LEFT)` | end the session and close the transport |
| `last_reason: String` | key of the last ending or failure (`TNetSession.REASON_*`, a handshake key or an `enter_failed` key), to compare without depending on the language |
| `is_online()`, `is_host()`, `local_addresses()`, `map_id()`, `remote_node(peer)` | queries |
| `local_peer_id() -> int` | this peer's id while online (1 on the host), 0 offline |
| `player_display_name(peer) -> String` | sanitized display name of any player, the local one included; `""` if unknown |
| `player_appearance_of(peer) -> String` | sanitized appearance path of any player; `""` for default or unknown |
| `players_pass_through() -> bool`, `configured_players_pass_through() -> bool` | the rule in force (the host's while online) and what this peer would host with |
| `appearance_texture(path) -> Texture2D` | the sheet for an appearance path, or null |
| `session`, `sync`, `transport` | the underlying objects (player list, counters, module channels) |

Signals: `status_changed(text)`, `session_started`, `session_ended(reason)`,
`session_failed(reason)`, `player_joined(peer, name)`, `player_left(peer)`,
`remote_player_spawned(peer, node)`, `remote_player_despawned(peer)`, `invite_code_ready(code)`,
`upnp_finished(mapped, public_address, message)`.

`session_started` fires once the local player is in the shared map: at once on the host, and on a
client after its first snapshot (not when the connection opens). `session_failed(reason)` fires
when the connection or handshake fails, and also when the authority refuses the map or the
snapshot times out: the node then leaves the session (outside `SceneMultiplayer.poll`, at the end
of its physics tick), closes the transport, frees remote nodes, sets the status to the reason and
emits `session_failed` without `session_ended`. A client therefore sees either `session_started`
... `session_ended`, or only `session_failed`.

When `TNetWorldSync` spawns a remote player in the map's world, the node creates a plain
`TesseraActor` (footprint from the actor; sheet: the player's appearance if
`appearance_texture` loads it, else `remote_sheet`, else the local player's sheet), adds it next to the local player (so the
y-sorted parent orders it) and binds it with `TesseraMap.attach_actor_node(node, actor)`: the
actor already lives in the world, has no controller and moves only through replicated
`force_step`s. Despawn calls `TesseraMap.detach_actor_node(node)` and frees the node. UIs can
decorate remote nodes (name labels) from `remote_player_spawned`, reading
`player_display_name(peer)`.

`appearance_texture(path)` only loads sanitized `res://` paths whose extension is an image or a
resource file (`png`, `webp`, `jpg`, `jpeg`, `svg`, `tga`, `bmp`, `tres`, `res`), that
`ResourceLoader.exists`, and that load as `Texture2D`; scenes and scripts are never loaded from a
remote claim. A missing sheet (an older or modded copy of the game) silently falls back.

Map ids are the map scene's `scene_file_path` (or the node name when it has none). The authority's
`map_loader` is `load_map_world`: it only accepts this map's id and the `res://` paths listed in the
exported `shared_maps` (`is_shared_map(id)`), so a client can never make the host instantiate an
arbitrary scene; anything else is refused. It instantiates the scene at that path outside the
tree, turns off player cameras, builds it, removes its `TesseraPlayer` actors and returns the
world. Every peer must therefore run the same map scenes, and a game with several maps lists them
in `shared_maps` on each map's network node.

When the map changes through `TMapTravel` (a warp's fade or a seamless connection), the session
is not ended. In `_exit_tree`, an online node that leaves while `TMapTravel.switching` or
`TMapTravel.is_traveling()` unbinds its signals and parks the session, the sync, the transport and a
`duplicate()` of itself in a static slot (`is_carrying()`); its remote nodes go with the old map. The
next map's `TesseraNetwork` adopts them in `_ready` (its own fresh session is dropped) or, when that
map has none, `TesseraMap.build` calls `follow_into(map)`, which adds the parked copy. Once the map
is built, the adopter calls `_on_started()`: entry points and `sync.set_local(world, map_id, actor)`,
so the player moves to the new map's room like any map change of `TNetWorldSync`, and
`session_started` fires again for the new node when its state has arrived (UIs of the new map
connect to it). `TMapTravel.cancel()` ends a parked session (`drop_carried`).

Seamless connections need the authority to accept a step off a map's edge: the map's `TWorld`
carries a `TMapEdges` (in its metadata, so it outlives the scene) whose move resolver lets players
onto free cells of connected maps; `load_map_world` attaches one to the worlds it loads for other
players' rooms.

Without a UI, the node reads the user arguments after `--` once the map is ready: `--host`,
`--host=PORT`, `--join=ADDRESS[:PORT]`, `--name=NAME`. Turn off `command_line` to ignore them.

## Tests

- `tests/net/test_net_ghosts.gd`: ghosts pass through characters and back, characters still block
  each other; over the loopback network with separate games each side sees the other as a ghost
  and its own player solid, a guest walks over a cell where only the host has a character with no
  step rejected, a character moved on the host stays where the guest's game has it, a character
  walks into a ghost's cell, and a ghost in between hides nothing from a trainer.
- `tests/net/test_net_lan_beacon.gd`: an announcement reaches a listener of the same game id with
  its name, players, port and address, another game's is ignored, at most one a second is sent, a
  quiet room is forgotten, a second listener on the same computer finds the room through the
  host's answer to its query; room codes are normalized and new ones are valid. The brokers are
  not used by the test suite (they are outside services); the internet room was tried by hand
  with two games in `~/.cache/tessera_tests/link_menu/menu.gd` (`code`, `code wrong`).
- `tests/net/test_net_sync.gd`: session and world sync over `TNetLoopback` with latency (handshake,
  accept, reject and rollback, contested cells, mid-step occupancy, late join, rooms, disconnects,
  timeouts, NPCs, turns and bumps, message sizes, channels, refused map, snapshot timeout, name and
  appearance sanitizing and replication, NPC turns without steps, slots freed after a stuck
  handshake, enter validation (short packets, re-enter, footprint, swimming, no free cell),
  disallowed speeds, held intents and bursts, idle room reuse and expiry, client scripted turns
  and their order with steps, entry points on map change and on join).
- `tests/net/test_net_collision.gd`: collisions between players, NPCs and the map across peers,
  checking on every peer that the authority's state is reached, no actor overlaps and the
  occupancy holds no ghost: player blocks player (host and guest, previous cell mid-step, bump
  replicated, no rollback), contested free cells (guest over host, host over guest, guest against
  guest: one winner, the loser bumps facing the cell), head-on swaps compared with an offline
  world, players walking at each other under latency never passing, NPCs (visible blocker, NPC
  taking a predicted cell, NPC blocked by a player, non-solid NPC, walk area), ledge jumps
  (landing occupancy, occupied landing, landing taken on the authority), bridge elevation for
  late joiners (players and NPCs) and for a lagging copy placed back on a bridge origin, swimming
  restored by a rollback, no spawn on a reserved jump landing, a fuzz of five players with latency,
  jitter and ledges, and leaving or dropping mid-step. All of these run with `players_pass_through`
  off. With it on: two players (guests, or host and guest) claiming one cell both get it with no
  rollback and no bump on any peer, head-on swaps (adjacent and walking under latency) pass, NPCs
  still block players and a stack of players blocks an NPC route, leaving or dropping one of two
  stacked players keeps the other's occupancy on every peer, a client configured with the opposite
  value adopts the host's (and gets its own back after leaving), spawns never land on water, ledges,
  walls or another level (swimmers may land on water), a player-occupied cell is a spawn only when
  nothing else is free (never with the flag off, never an NPC's cell), and a fuzz of five players
  and two wandering NPCs with latency and jitter keeps NPCs off everyone while players overlap.
  `test_net_sync` runs with the flag off.
- `tests/net/test_net_transports.gd`: invite code round trip and rejection of garbage and wrong-type
  codes, WebRTC unavailable without the extension (skipped when it is installed), a real ENet
  host and client on 127.0.0.1 (handshake, one accepted step, leave) with UPnP off, the UPnP logic
  with a fake `TNetPortMapper` (mapped, carrier-grade NAT, refused, no router, not allowed,
  timeout with a late mapping removed, leaving during discovery, cleanup on leave), and
  `TesseraNetwork` nodes on maps over ENet (remote node with the client's appearance sheet, display
  names, `local_peer_id`, `session_started` after the snapshot, a client on a map the host lacks
  getting `session_failed`). Every network wait is a polling loop with a 5 second deadline.
- Real WebRTC (opt-in): with `TESSERA_WEBRTC_EXTENSION_DIR` pointing at a folder that holds the
  webrtc-native `.gdextension` (or a parent of it, up to 4 levels), `test_net_transports` builds a
  throwaway project in `~/.cache/tessera_tests/webrtc_project` (minimal `project.godot`, a copy of
  `addons/tessera_runtime`, the extension folder under `addons/`, `tests/lib/t_test.gd`,
  `tests/lib/t_core_fixtures.gd`, `tests/lib/net_webrtc_peers.gd`), imports it and runs
  `net_webrtc_peers.gd` in a child Godot (same lock and caps, since it runs inside the test).
  That script runs two real WebRTC peers in one process over localhost without STUN, exchanging
  invite and answer codes: handshake, snapshot, one accepted step, leave. It prints the measured
  code lengths. The copy is deleted afterwards. Without the variable the test prints a skip line.
  ```
  TESSERA_WEBRTC_EXTENSION_DIR=~/path/to/addons/webrtc_native tests/run.sh test_net_transports
  ```
- Real UPnP (opt-in, touches the router): `tests/manual/test_net_upnp_real.gd` hosts ENet on a random
  port, asks the real router for a mapping, prints the outcome and removes it. It only does so with
  `TESSERA_REAL_UPNP=1` (otherwise it prints a skip line) and is not in `run_all.sh` (it skips `tests/manual/`):
  ```
  TESSERA_REAL_UPNP=1 TESSERA_TEST_IMPORT=1 tests/run.sh test_net_upnp_real
  ```

- `tests/net/test_net_talk.gd`: talks over `TNetLoopback`: a client's talk pauses and turns the
  NPC on the authority and every peer sees the turn, only the target pauses online, the request
  size, a target mid-step (the authority waits, the NPC resumes its route after the talk), two
  clients talking to one NPC, a target out of reach refused, a player leaving mid-talk (the
  authority resumes the NPC, the client keeps the talk locally), the host's own talks and
  `pause_all` restored offline.

- `tests/net/test_net_map_change.gd`: two real games over ENet on 127.0.0.1. The test hosts on the
  pokebw2 demo's Petalburg and starts a second Godot process as the guest
  (`tests/lib/net_map_change_guest.gd`, read through `OS.execute_with_pipe`). They run to opposite
  routes through seamless connections and back; it checks that the session goes on, the rooms per
  map, that they do not see each other apart and that the host sees the guest on the cell the guest
  reports.

- `tests/net/test_net_latency.gd`: the same two games far apart. The guest joins through
  `TNetDelayRelay` (`tests/lib/net_delay_relay.gd`, a UDP relay on its own thread: 150 ms each way,
  up to 30 ms of jitter kept in order, 2 % loss; `TESSERA_NET_ONE_WAY_MS`, `TESSERA_NET_JITTER_MS`
  and `TESSERA_NET_LOSS` change it). The whole scenario must pass and it prints what players feel.
  Measured on the development machine (AMD Ryzen with Renoir graphics, Linux):

  | Route | ENet round trip | Host sees the guest start walking | Host has the guest on the next map | Corrected steps |
  |---|---|---|---|---|
  | 150 ms each way, 30 jitter, 2 % loss (South America to East Asia) | 345-350 ms | 200-340 ms | 180 ms | 0 |
  | 250 ms each way, 60 jitter, 5 % loss | 576 ms | 310 ms | 300 ms | 0 |

  Each player always walks without delay on their own screen (prediction); the others are seen
  about one trip late, and map changes stay seamless for the one who walks.

Run with `tests/run.sh test_net_sync test_net_transports test_net_collision test_net_talk test_net_map_change test_net_latency`.

## Limits

- No host migration: when the host leaves, the session ends for everyone.
- Only movement (steps, turns, bumps, spawns, teleports) and the start and end of talks to NPCs
  are replicated. Dialogue, events, inventory and anything modules add travel on their own
  channels.
- The authority validates movement only; anything else a client claims must be validated by the
  module that receives it.
- Name and appearance are fixed when joining; changing them needs a rejoin (or a module message).
  An appearance is only a path: every copy of the game must ship that sheet.

## Text and translation

Everything the network code shows to players is a `runtime.csv` key with the `NET_` prefix
(`NET_REASON_*`, `NET_REFUSE_*`, `NET_ENET_*`, `NET_UPNP_*`, `NET_WEBRTC_*`, `NET_INVITE_*`,
`NET_SESSION_*`), translated on the peer that shows it with `TranslationServer.translate(key)` and
named placeholders (`{port}`, `{address}`, `{error}`, `{map}`). Nothing translated travels: the
handshake result and `MSG_REFUSE` carry numeric codes and each peer turns them into its own
language. The UPnP worker thread only picks the key; the text is built on the main thread when the
result is collected. Player names (and the `"Player <id>"` fallback the host may send) are names,
never translated. `TesseraNetwork` keeps its signals: they carry translated text, and
`last_reason` / `transport.status_key` give the language-independent key. See `docs/dev/I18N.md`.
