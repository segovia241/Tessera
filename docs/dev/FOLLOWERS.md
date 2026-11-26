# Followers

Characters that walk behind a player in one line: the player, then the **companion** (an NPC, as
Cheren or Hugh on Black 2 / White 2's routes), then the followers modules add (the `pokebw2`
module adds the **party Pokémon**, as in HeartGold / SoulSilver). Ported from NoomEngine
(`addons/nova_rpg/rpg_followers.gd`, `docs/FOLLOWERS.md`) and pokebw2 (`src/ov012/pair_sys.c`,
`src/ov036/field_actor_movecode_pair.c`). For game makers: `docs/user/FOLLOWERS.md`.

Code:

| File | Class | Module |
|---|---|---|
| `addons/tessera_runtime/core/t_follow.gd` | `TFollow` (actor component: the follow move code) | rpg |
| `addons/tessera_runtime/followers/t_followers.gd` | `TFollowers` (the line of one player, sources, companion, surf, connections, remote lines, strip sheets) | rpg |
| `addons/tessera_runtime/followers/t_followers_section.gd` | `TFollowersSection` (save section `tessera.followers`) | rpg |
| `addons/tessera_runtime/followers/t_followers_script.gd` | `TFollowersScript` (`actorpair*` commands) | rpg |
| `addons/tessera_runtime/net/sync/t_net_followers.gd` | `TNetFollowers` (runtime channel 2) | rpg |
| `addons/tessera_pokebw2/followers/t_bw2_followers.gd` | `TBw2Followers` (party source, option, sheets) | pokebw2 |
| `addons/tessera_pokebw2/art/pokemon/overworld/` | the Pokémon overworld strips | pokebw2 |

Tests: `tests/pokebw2/test_followers.gd` (eligibility, sheets, line, walk, run, turn, pass
through, surf, talk, option, companion commands, persistence across maps, connections, save and
load, maps without followers), `tests/net/test_net_followers.gd` (two peers over ENet: each sees
the other's followers, walking, hiding while swimming or surfing, changing). Captures:
`tests/ui/scene_lib/capture_followers.gd`.

## How it works

- A map gets a `TFollowers` when the player enters it (`TMapTravel.events().map_entered`, hooked by
  `followers/tessera_boot.gd`). It is an internal child of the map, found with `TFollowers.of(map)`
  or `TFollowers.current()`.
- Each follower is a plain `TesseraActor` added next to the head (the player's parent, y-sorted).
  Its `TActor` loses its controller and gets a `TFollow` component and `follower = true`.
  `TWorld.order_after` keeps it right after its leader in the world's tick order, so the whole
  line steps on the same tick (B2W2's follow move code runs at the player's priority +1).
- `TFollow.tick` records each change of the leader's cell (`motion_to` while it moves, so a far
  jump counts as one change of two cells) with the leader's motion, and walks the queue: one cell
  away steps there; two straight cells jumps (`JUMP_FAR`); farther appears there. Speed:
  `step_motion` (walk stays walk, run becomes `FAST`, faster stays faster, a current stays a
  current, jumps and hops become `FAST`; two or more steps behind goes one speed faster). A turn
  in place does not move the line.
- Followers do not block the player nor each other: `TWorld.passes_through` lets a player or a
  follower walk through a follower. NPCs are still blocked by them.
- `refresh()` rebuilds the line: the saved companion, then the sources' `TFollowers.Spec`s.
  A follower whose key and sheet stay keeps its node and place; new ones come out at the end.
  Followers whose leader changed are put behind it again (`place_behind`), and so are all after
  them.
- `place_behind`: behind the leader when that cell can be stood on (inside the map, not blocked,
  not water, not a ledge or counter, a compatible elevation, nobody there), else left or right,
  else in front; with no room, on the leader's cell and hidden until the leader moves.
- Surf: while the head `is_surfing()` (the shared `TesseraActor` interface the Surf branch also
  adds) or its actor is `swimming`, every follower is `suspended`: hidden on the head's cell. When
  it lands they come out with `place_all()`, so beside it on land.
- Talking to a follower runs its `TesseraEvent` (its message): `TesseraMapScripts.add_event`
  registers events of characters added while the map runs.

### Companion

| pokebw2 | NoomEngine | Tessera |
|---|---|---|
| `ActorPairSet` (`Scrcmd_PairSys_ActorPairSet`): move code `FOLLOW_PLAYER`, uid 0xFE, flag 0x966 + work 0x4043 | `pair_set(npc, persistent, trainer)` | `TFollowers.pair_set(node, persistent, trainer)`, script `actorpairset(CHARACTER, PERSISTENT, TRAINER)` |
| `ActorPairEnd(scrId, moveCode)` | `pair_end(movement_type)` | `pair_end(facing)`, `actorpairend(DIR_X)`: with a direction it stands still looking there, without one it gets back the movement it had |
| `ActorPairSetMoveEnable` | `pair_set_move_enable` | the same, `actorpairsetmoveenable(TRUE/FALSE)` |
| `ActorPairGetTrID` / `GetNowFollowerAllyTrID` | `pair_trainer()` | `TFollowers.pair_trainer()` (a name), `actorpairgettrid(VAR)` (its number or constant value) |
| `FieldFollowWk` in GameData | `PlayerData.npc_follower` | `TFollowersSection` (`tessera.followers`): persistent, sheet, name, script (absolute `res://file.pks:Label`), message, local id, trainer, scene, node path |
| `TryRespawnFollowActor` (persistent: a new actor behind the player) | copy with the same graphics | a copy with the same sheet, script and message, behind the player; on its own map the original node |
| `ShutdownFollowWork` (not persistent, map change) | ends | ends on a warp; a connection takes it along |
| `GameData_CheckPairFlag` | `has_pair()` | `TFollowers.is_paired()` |

### Pokémon

- `TBw2Followers.eligible(members, count)`: the first members with HP that are not eggs, up to
  `count` (NoomEngine's rule). A member without a sheet is skipped, not replaced.
- `count()` is the option `pokebw2/followers` (0..6, default 1; NoomEngine's `followers` flag),
  in the options screen (game section) and in the debug menu (`pokebw2.followers`).
- Sheets: `<dir>/<species id>/normal.png`, `shiny.png`, `female.png`, `female_shiny.png`, in
  `res://assets/pokemon/overworld` first (a game's own) and then the module's art. Female and shiny
  when there is one, else the nearest; a form without a sheet uses its base species.
- The files are NoomEngine's strips (six square frames in a row: down ×2, up ×2, left ×2).
  `TFollowers.load_sheet(path, FLAG_STRIP)` turns them into a character sheet (3 columns: stand,
  step, step; 4 rows, the right row the left one mirrored), once per file.
- They step in place while standing (`TesseraActor.idle_animation`, every 16 ticks, NoomEngine's
  rate).
- The line is rebuilt when the party changes, a screen closes or the option changes.
- Talking to one says `FOLLOWER_POKEMON_HAPPY` ("{name} seems happy to be with you.").

### Maps

- `TMapProperties.allow_followers` off: no line at all on that map. A persistent companion stays
  saved and comes back on the next map; one that is not persistent ends there.
- `TBw2MapProperties.party_followers` off: no Pokémon; the companion still follows.

### Connections and warps

- A warp (fade and scene change) builds the line again behind the player.
- Walking into a connected map swaps the scene at once: the leaving `TFollowers` keeps the shape
  of the line relative to the player (cells, facings, queues) in `_carried`, and the new map's
  line takes it, so nothing jumps. A companion that is not persistent comes along (in pokebw2 the
  actor stays on a zone change without reload).

### Multiplayer

- Every peer draws the other players' lines: `TNetFollowers` sends `TFollowers.looks()` (sheet
  path and flags per follower) on runtime channel 2 when it changes; the host keeps every list,
  relays it and sends all of them to a peer that joins. Paths are checked like appearances
  (`TNetSession.sanitize_appearance`). `TesseraNetwork` builds a remote line
  (`TFollowers.attach_remote`) behind each remote actor and rebuilds it when its looks change.
- Follower actors are local decoration on each peer: the authority never replicates them as NPCs
  (snapshot, steps, turns), clients ignore NPC packets for an id that is a follower here, and a
  talk with a follower is answered locally instead of by the authority.
- A remote line hides while its head `is_surfing()` or its replicated actor is `swimming`.

## Not ported, or different

| What | Why |
|---|---|
| A second `ActorPairSet` while one follows: pokebw2 still changes the second actor's move code; NoomEngine refuses | refused, as NoomEngine (the script gets an error) |
| The companion's uid 0xFE (`FOLLOWER_ACTOR_ID`) | scripts keep naming it by its own local id or node name |
| pokebw2 makes a respawned follower hidden on the player's cell unless `behind` (`updateFollowerModel` shows it later) | placed behind the player at once, as NoomEngine |
| pokebw2 steps toward the player's previous cell from any distance | NoomEngine's rule: farther than two cells appears there |
| A ledge jump: pokebw2 copies the jump command | NoomEngine's: a fast step, then a jump of two cells on the next move |
| `FOLLOW_PAIRED_TRAINER` (two trainers turning to each other) | not needed by the companion |
| `place_behind` also refuses ledges and counters | NoomEngine only checks collision; a follower on a ledge looked wrong |
| The tag battle with `pair_trainer()` | the battle side (M4-01) does not read it yet |
| Cycling | Tessera has no bike yet; the follower would walk `FASTER` behind it |
| Surf itself | the Surf branch; this one only reacts to `is_surfing()` |
| NoomEngine's 3D follower (`Seguidor3DBW2`) | no 3D field |
| Pokémon messages per species, friendship | one message, as NoomEngine |

## Art credits

`addons/tessera_pokebw2/art/pokemon/overworld/<species>/` (36 species, 81 files): copied from
NoomEngine's template (`_templates/project_base/graphics/pokemon/overworld/<species>/ow*.png`),
renamed `ow.png` → `normal.png`, `ow_shiny.png` → `shiny.png`, `ow_female.png` → `female.png`,
`ow_female_shiny.png` → `female_shiny.png`; the pixels are unchanged. NoomEngine imported them with
`tools/rpg/import_overworld_sprites.py`: the main source is PokemonGodotPersonal
(`assets/graphics/animatedPokemonSprites/<species>/overworld*.png`); the female sheets come from
pokebw2's field actors (`res/field/actors/pokemon/`, Pokémon Black 2 / White 2 by Game Freak /
Nintendo), reordered, and their shiny versions were recoloured by that tool. Missing variants are
copies of the nearest. These should be listed in the project's credits.

The companion in the captures and tests uses `templates/pokebw2/assets/bw2/characters/bianca.png`.
