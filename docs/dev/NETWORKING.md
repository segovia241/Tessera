# Networking

`addons/tessera_runtime/net/` holds the multiplayer runtime. It is pure `RefCounted` code on top
of Godot's `MultiplayerPeer`; the only node is `TesseraNetwork` in `nodes/`, which wires it to a
`TesseraMap`. The binding model is in `docs/dev/ARCHITECTURE.md` (Multiplayer model); this file
describes how the code implements it.

## Files

| File | Class | Role |
|---|---|---|
| `t_net_session.gd` | `TNetSession` | Connection lifecycle, handshake, player list, channels, keepalive |
| `t_net_world_sync.gd` | `TNetWorldSync` | Step replication on channel 1: intents, validation, rollback, snapshots, rooms |
| `t_net_codec.gd` | `TNetCodec` | Length-prefixed strings and base64url |
| `t_net_transport.gd` | `TNetTransport` | Base of every transport |
| `t_net_enet_transport.gd` | `TNetEnetTransport` | ENet over UDP, with UPnP |
| `t_net_webrtc_transport.gd` | `TNetWebRtcTransport` | WebRTC data channels, STUN / TURN |
| `t_net_signaling.gd` | `TNetSignaling` | Base of every signaling provider for WebRTC |
| `t_net_invite_signaling.gd` | `TNetInviteSignaling` | Manual signaling with invite codes |
| `t_net_invite_code.gd` | `TNetInviteCode` | Invite code format |
| `t_net_loopback.gd`, `t_net_loopback_peer.gd` | `TNetLoopback`, `TNetLoopbackPeer` | In-memory network with latency in ticks, for tests |
| `nodes/tessera_network.gd` | `TesseraNetwork` | Scene node: host / join, remote player nodes |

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
   - client → host: `u8 0x54, u16 PROTOCOL_VERSION, str8 game_id, str8 player_name`;
   - host → client: `u8 0x54, u16 PROTOCOL_VERSION, str8 game_id, u8 result`.
   The host checks, in order: header, protocol version, game id, `accept_new_players`,
   `max_players` (pending joins count). `AUTH_OK` completes authentication; any other result is
   sent back and the peer is disconnected `KICK_DELAY_TICKS` (30) ticks later, so the reason
   arrives first. The client double-checks version and game id in the host's answer and fails with
   `reason_text(result)` ("protocol version mismatch", "different game", "session full",
   "malformed handshake", "session closed to new players").
4. **Online**: the host sends the newcomer `MSG_PEER_LIST`, tells everyone else `MSG_PEER_JOINED`
   and emits `player_joined`. The client emits `started` when `connected_to_server` fires.
5. **Keepalive**: every `ping_interval_ticks` (60) the host pings each client and each client
   pings the host (`[0, 4]`, 2 bytes, unreliable). Any packet refreshes the sender's last-heard tick.
6. **Timeouts**: `connect_timeout_ticks` (600) while connecting (also the auth timeout, in
   seconds = ticks / 60); `peer_timeout_ticks` (600) of silence drops a client on the host
   (`MSG_PEER_LEFT` to the others, `player_left`) or ends the session on a client
   ("connection lost").
7. **End**: `leave()` closes the peer. A session that was online emits `ended(reason)`
   ("left", "host disconnected", "connection lost"); one that never got online emits
   `failed(reason)` ("could not connect", "connection timed out", "handshake timed out", or a
   handshake reason). Endings that happen inside `SceneMultiplayer.poll()` are deferred to the end
   of `poll()`.

Counters `packets_sent`, `packets_received`, `bytes_sent`, `bytes_received` count channel payloads
(transport headers excluded).

## Channels

| Id | Owner |
|---|---|
| 0 | `TNetSession` (handshake follow-up, player list, pings) |
| 1 | `TNetWorldSync` |
| 2..31 | reserved for the runtime |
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
| `MSG_PEER_LIST` (1) | `0, 1, u16 count, count × (u32 peer, str8 name)` |
| `MSG_PEER_JOINED` (2) | `0, 2, u32 peer, str8 name` |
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
   same tick: the lower peer id wins.
4. Validation of one intent:
   - a stale epoch (sent before the client learned of a rollback) is dropped silently;
   - the origin must be the actor's authoritative cell (its destination if a motion is in
     progress), otherwise reject with `TCollision.BLOCKED`;
   - a motion in progress is cancelled, then `TWorld.check_step(actor, dir, speed)` runs on the
     authority's world, the same rules as NPCs. Non-zero flags reject.
5. **Accepted**: `force_step` on the authority. Its `step_started` broadcasts `MSG_STEP` (12 bytes)
   to every other player in that room. Receivers apply it with `force_step` after placing the
   actor on the origin cell if it is elsewhere; `force_step` completes a motion still in progress,
   so peers that lag behind converge.
6. **Rejected**: the authority bumps the peer's epoch and sends `MSG_REJECT` (12 bytes) with the
   new epoch, the sequence number, the authoritative cell, facing and the collision flags. The
   client places its actor there (`place_actor`, rollback) and emits `local_rejected(cell, flags)`.
   Intents already in flight carry the old epoch and are ignored, so one reject undoes a whole run
   of optimistic steps. The other players never saw the rejected steps.

The host's own player and NPCs step on the authority's world directly; their `step_started` is
broadcast as `MSG_STEP` (owner = peer 1) and `MSG_ACTOR_STEP` (NPCs, by actor id). With
`replicate_npcs` (default on) clients pause their NPC controllers and follow the authority; NPC ids
match because every peer builds the same map scene. Turning it off lets each peer run its own NPCs
(deterministic only while nobody disturbs them).

`teleport_actor(actor, cell, facing)` (authority only) moves any actor and sends `MSG_PLACE`; when
the actor is a client's player, that client also gets a reject with flags 0 so its epoch moves on.

### Entering a map and late join

When the session starts (and whenever the local player changes map), a client calls
`set_local(world, map_id, actor)`: it pauses its own controller, bumps a serial and sends
`MSG_ENTER` (cell, facing, footprint, swimming flag, map id). Until the matching snapshot arrives
`is_waiting_snapshot()` is true and every other world message is ignored.

The authority finds or creates the room for that map id, moves the player out of its previous
room (`MSG_LEAVE` there), spawns or moves its actor to the nearest free cell within
`spawn_search_radius` (8) of the requested one, bumps its epoch and answers with `MSG_SNAPSHOT`:
the client's authoritative cell and facing, every other player in the room, and the cell and facing
of every non-player actor. The others in the room get `MSG_SPAWN`. The client drops stale remote
actors, places itself, spawns the remote players, places the NPCs, pauses their controllers and
resumes its own. A late joiner therefore sees players and NPCs exactly where the authority has them.

### Rooms

The authority keeps one `Room` per map id that has players: its `TWorld`, the player actors by peer
and the owner of each actor id. The host's own map is the local room and is ticked by the game
loop. Other rooms are built with `map_loader: Callable(map_id) -> TWorld` and ticked in
`pre_tick()`. A room closes when its last player leaves (never the local one). When the host
itself changes map, its old room gets a fresh world from `map_loader` if players remain there,
and those players get new snapshots. Players on different maps never block each other. A client
whose map id the authority cannot load gets no snapshot and keeps waiting; give the map loader
every map a client can enter.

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
| `MSG_SNAPSHOT` (3) | A→C | 14 + 11 P + 9 N | `u8 serial, u8 epoch, s16 x, s16 y, u8 facing, u8 flags, u16 P, P × (u32 peer, s16 x, s16 y, u8 facing, u8 size_x, u8 size_y, u8 flags), u16 N, N × (u32 actor_id, s16 x, s16 y, u8 facing)` |
| `MSG_SPAWN` (4) | A→C | 14 | `u32 peer, s16 x, s16 y, u8 facing, u8 size_x, u8 size_y, u8 flags` |
| `MSG_STEP` (5) | A→C | 12 | `u32 peer, s16 from_x, s16 from_y, u8 dir, u8 speed` |
| `MSG_ACTOR_STEP` (6) | A→C | 12 | `u32 actor_id, s16 from_x, s16 from_y, u8 dir, u8 speed` |
| `MSG_REJECT` (7) | A→C | 12 | `u8 epoch, u16 seq, s16 x, s16 y, u8 facing, u16 flags` |
| `MSG_LEAVE` (8) | A→C | 6 | `u32 peer` |
| `MSG_PLACE` (9) | A→C | 12 | `u8 kind (0 player, 1 actor), u32 id, s16 x, s16 y, u8 facing` |

`flags` bit 0 is swimming. `dir` is a `TDir`, `speed` a `TMotion` id. `str8` is a one-byte length
and UTF-8 bytes (cut at 255), `str16` the same with a `u16` length (`TNetCodec`).

Bandwidth: a walking player sends one 13-byte intent per tile (16 frames at walking speed, 8
running), plus a 2-byte ping per second while idle. Each accepted step costs 12 bytes per other
player in the room. ENet adds its own headers and range-coder compression.

## Transports

`TNetTransport` is the interface:

| Member | Meaning |
|---|---|
| `peer: MultiplayerPeer` | the peer to give to `TNetSession.host` / `join`, once created |
| `status: String`, `status_changed(text)` | human-readable progress and errors |
| `peer_created(peer)` | emitted when `peer` exists (synchronously for ENet, after the invite exchange for a WebRTC joiner) |
| `kind() -> StringName` | `&"enet"`, `&"webrtc"` |
| `is_available()`, `unavailable_reason()` | false and a reason when the platform lacks support |
| `poll()` | once per tick; the session polls the peer itself, transports poll what the peer does not |
| `close()` | closes the peer and releases resources |

`TNetLoopback` is not a transport but a hub that creates `TNetLoopbackPeer`s (a
`MultiplayerPeerExtension`) with a latency in ticks; tests call `advance()` once per tick.

### ENet

`TNetEnetTransport.host(port = 47800, max_clients = 16, bind_address = "*")` and
`join(address, port = 47800)`. `parse_address` accepts `host`, `host:port`, `[ipv6]` and
`[ipv6]:port`. Both ends enable the range coder and set each peer's ENet timeout to
`peer_timeout_ms` (10 s). `local_addresses()` (static) lists the machine's IPv4 LAN addresses for
the host to show.

UPnP, when `use_upnp` is true (default), starts after hosting on a background thread:
`UPNP.discover(upnp_timeout_ms = 2000, 2, "InternetGatewayDevice")`, `add_port_mapping` for the UDP
port and `query_external_address`. The result comes back on the main thread through
`upnp_finished(mapped, public_address, message)` and `status`. A private external address (10/8,
172.16/12, 192.168/16, 100.64/10, 127/8) means carrier-grade NAT: the port is mapped on the router
but internet players still cannot reach it, and the message says so. `close()` cancels a running
discovery and deletes the mapping on another thread. Set `use_upnp = false` to skip it (tests do).

### WebRTC

`TNetWebRtcTransport` uses `WebRTCMultiplayerPeer`. `is_supported()` is true on web exports and
when the `webrtc-native` GDExtension registered `WebRTCLibPeerConnection`; otherwise
`is_available()` is false, `unavailable_reason()` explains it, and `host()` / `join()` return
`ERR_UNAVAILABLE` without creating any WebRTC object. The extension goes in the game project's
`addons/webrtc/`; Tessera does not ship it.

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
invalid, without printing errors. A typical offer with three candidates is about 740 characters;
SDP is mostly random fingerprints and keys, so compression saves little.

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
`maps/demo_map.tscn` has one named `Network`). It owns one `TNetSession`, one `TNetWorldSync` and the
current transport, and sets `process_physics_priority = -1` so that every physics tick runs, in
order: `transport.poll()`, `session.poll()`, `sync.pre_tick()`, then the map's own tick.

Exported: `map` (default: closest `TesseraMap` ancestor), `player` (default: the map's first
`TesseraPlayer`), `game_id` (default: the project name), `player_name`, `max_players`, `port`,
`use_upnp`, `remote_sheet` (default: the local player's sheet), `command_line`.

API for the app or game UI:

| Call | Effect |
|---|---|
| `host_enet(port = -1) -> Error` | host with ENet (UPnP if `use_upnp`) |
| `join_enet(address) -> Error` | join `address` or `address:port` |
| `host_webrtc() -> Error`, `create_invite() -> int` | host with WebRTC, make one invite per player |
| `join_webrtc() -> Error`, `submit_code(code) -> Error` | paste a code (the joiner pastes the invite, the host pastes each answer) |
| `webrtc_available() -> bool` | false without `webrtc-native` |
| `start_with_peer(peer, hosting) -> Error` | any other `MultiplayerPeer` (loopback, relay) |
| `leave(reason = "left")` | end the session and close the transport |
| `is_online()`, `is_host()`, `local_addresses()`, `map_id()`, `remote_node(peer)` | queries |
| `session`, `sync`, `transport` | the underlying objects (player list, counters, module channels) |

Signals: `status_changed(text)`, `session_started`, `session_ended(reason)`,
`session_failed(reason)`, `player_joined(peer, name)`, `player_left(peer)`,
`remote_player_spawned(peer, node)`, `remote_player_despawned(peer)`, `invite_code_ready(code)`,
`upnp_finished(mapped, public_address, message)`.

When `TNetWorldSync` spawns a remote player in the map's world, the node creates a plain
`TesseraActor` (footprint from the actor, `remote_sheet`), adds it next to the local player (so the
y-sorted parent orders it) and binds it with `TesseraMap.attach_actor_node(node, actor)`: the
actor already lives in the world, has no controller and moves only through replicated
`force_step`s. Despawn calls `TesseraMap.detach_actor_node(node)` and frees the node. UIs can
decorate remote nodes (name labels) from `remote_player_spawned`.

Map ids are the map scene's `scene_file_path` (or the node name when it has none). The authority's
`map_loader` is `load_map_world`: it instantiates the scene at that path outside the tree, turns
off player cameras, builds it, removes its `TesseraPlayer` actors and returns the world. Every peer
must therefore run the same map scenes.

Without a UI, the node reads the user arguments after `--` once the map is ready: `--host`,
`--host=PORT`, `--join=ADDRESS[:PORT]`, `--name=NAME`. Turn off `command_line` to ignore them.

## Tests

- `tests/test_net_sync.gd`: session and world sync over `TNetLoopback` with latency (handshake,
  accept, reject and rollback, contested cells, mid-step occupancy, late join, rooms, disconnects,
  timeouts, NPCs, turns and bumps, message sizes, channels).
- `tests/test_net_transports.gd`: invite code round trip and rejection of garbage and wrong-type
  codes, WebRTC unavailable without the extension (skipped when it is installed), a real ENet
  host and client on 127.0.0.1 (handshake, one accepted step, leave) with UPnP off, and two
  `TesseraNetwork` nodes on two maps over ENet. Every network wait is a polling loop with a
  5 second deadline.

Run with `tests/run.sh test_net_sync test_net_transports`.

## Limits

- No host migration: when the host leaves, the session ends for everyone.
- Only movement is replicated (steps, turns, bumps, spawns, teleports). Interactions, events,
  inventory and anything modules add travel on their own channels.
- The authority validates movement only; anything else a client claims must be validated by the
  module that receives it.
- Clients see other players with one sheet (`remote_sheet`); per-player appearance needs a module
  message.
