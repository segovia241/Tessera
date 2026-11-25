# Battles

Battles use Pokémon Showdown's rules. Whatever the opponent (the computer, a second player on the
same machine, or a player online), your battle scene talks to one `TBattleClient` per player: it
receives what that player may see, is asked to choose when it is their turn, and takes their
choice. The simulation never runs in the frame, so the game does not stutter while a turn resolves.

Teams are Showdown export text (what Showdown's teambuilder exports):

```
Sparky (Pikachu) @ Light Ball
Ability: Static
Level: 50
- Thunderbolt
- Quick Attack
```

## Against the computer

```gdscript
var setup: TBattleSetup = TBattleSetup.vs_ai(player_team, rival_team, TBattleBackend.SINGLES, "Red", "Blue")
var battle: TBattleSession = TBattleSession.new(setup)
var client: TBattleLocalClient = battle.client("p1")
client.events_received.connect(_play_events)
client.request_received.connect(_show_menu)
client.ended.connect(_on_battle_over)
battle.start()
```

In the menus, send the player's choice with `client.choose("move 1")`, `client.choose("switch 3")`,
`client.choose("move 2 terastallize")`; in doubles one choice per Pokémon with its target:
`client.choose("move 1 2, move 3 1")`. `client.undo()` takes the choice back before the turn starts,
`client.forfeit()` gives up. If a choice is not allowed, `choice_rejected` tells why.

Until the Showdown engine is wired in (`TBattleSession.backend_factory`), pass the simulator as the
second argument: `TBattleSession.new(setup, TShowdownEngine.new())`.

The computer picks random legal moves by default. To give it another brain, pass any `TBattleAI`
before starting: `battle.set_ai("p2", my_ai)`. Use `TBattleBackend.DOUBLES` for double battles.

## Two players on one machine

```gdscript
var battle: TBattleSession = TBattleSession.new(TBattleSetup.hot_seat(team_1, team_2))
var player_1: TBattleLocalClient = battle.client("p1")
var player_2: TBattleLocalClient = battle.client("p2")
battle.start()
```

Each client only shows its own player's secrets (exact HP, items, moves), so show one at a time.

## Online

Battles go through the multiplayer session (see `MULTIPLAYER.md`). Create a `TBattleNet` on every
copy of the game once the session is online and call its `poll()` every tick:

```gdscript
var battles: TBattleNet = TBattleNet.new(session)
battles.challenged.connect(func(from: int, id: int, format: String) -> void:
	battles.accept(from, id, my_team))
battles.battle_started.connect(func(client: TBattleNetClient) -> void:
	open_battle_scene(client))
battles.challenge(other_player_id, TBattleBackend.SINGLES, my_team)
```

- Challenge a player with `challenge`; they `accept` (with their team) or `decline`; you may
  `cancel_challenge`. `challenge_closed` says why a challenge ended (declined, cancelled, busy,
  gone, invalid).
- The host runs every battle, also between two other players, and sends each player only what
  their side may see. Teams are only sent to the host.
- A player who leaves, or takes longer than `choice_timeout_ticks` (two minutes by default) to
  choose, loses. If the host leaves, every battle ends. `client.end_reason` says why.
- `spectate(player_id)` watches the battle a player is in, without anyone's secrets.

## Replays

`battle.record` keeps the setup (with its seed) and every choice in order, which is enough to play
the same battle again. It is a Resource, so it can be saved with `ResourceSaver`.
