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

## Battles between players on the field

In a multiplayer session (see `MULTIPLAYER.md`) the Pokémon module wires `TBattleNet` to the field
by itself (`addons/tessera_pokebw2/battle/link/`): every map with a **Network** node works, nothing to
add. Walk up to another player and press the interact button:

- A menu asks **Battle**, **Team up** or **Cancel**.
- **Battle**: the other player is asked "X wants to battle you! Will you accept?". On yes both games
  open the battle screen, a singles battle with each party; the host's game runs it. It opens as a
  trainer battle: the other player shows in front with their own sprite (Nate, or Rosa for a girl),
  "You are challenged by X!", and sends out their Pokémon; then you, seen from behind, throw yours.
  Each game tells the others whether its player is Nate or Rosa when it joins.
- **Team up**: the other player is asked "X wants to team up against Y!". On yes both fight together
  against the computer (a multi battle: each brings the first three Pokémon that can fight and plays
  its own). The computer's trainer is the host's `TBw2LinkBattles.partner_foe_name` (a translation key
  or a name) and `partner_foe_party` ("Species level"); the template's test woods use the Team Aqua
  Grunt with a Poochyena and a Shroomish at level 9.
- As in Black 2 / White 2's link battles, the party is not changed: no experience, no money, HP and
  PP as before. The rules are B2W2's: no team preview, no Terastallization, no Dynamax
  (`TBw2LinkEngine`).
- A player who is busy (in a battle, a script, a message or a menu) declines at once; a refusal,
  a player who left or one already battling is said with the challenge's reason.

While a player battles (a wild Pokémon, a trainer or another player) everybody sees a Poké Ball rocking
over their character (`addons/tessera_pokebw2/battle/link/battle_badge.tscn`, a scene to restyle; its
place is `TBw2LinkBattles.badge_offset`). Each game tells the host when it starts and ends a battle and
the host passes it on, also to players who join later. Trainers are beaten per player: each keeps the
trainers it beat in its own save, so a trainer that one player beat does not challenge that player again,
while the others can still battle it. A trainer sees and walks up to the player of the game it runs on.

**Follow** (in the same menu) asks the other player "X wants to follow you. Will you let them?". On yes
your character walks behind theirs by itself (`TBw2LinkFollow`, on the cell they left, through doors,
exit mats and map edges); moving with the pad or **Stop following** ends it. While following you do not
get stuck on your own game's characters (you are a ghost in your own game too while following), set off
no event by stepping, start no wild encounter and no trainer sees you. The leader's encounters become the pair's battles: wild Pokémon come two at a time, and both
players fight the wild Pokémon or the trainer together, each its own Pokémon, on the same battle screen
in both games (the trainer's or the wild Pokémon's entrance, the two players throwing from behind:
`near_trainer` the leader, the doubles layout's `near_partner` its follower). A trainer beaten this way
is beaten in both saves and both get its prize; the party is not changed otherwise (no experience). If
the follower's game cannot join, the leader battles alone.

To try it on one computer, run the template's game twice in Petalburg Woods (the truck's guide
takes you there), one with `--host`, the other with `--join=127.0.0.1` (see "Try it on one
computer" in `MULTIPLAYER.md`).

Not done yet: B2W2's own end messages for link battles, doubles and triples duels (only singles from
the field), and the other player's ball gauge at the start of a duel.

## Replays

`battle.record` keeps the setup (with its seed) and every choice in order, which is enough to play
the same battle again. It is a Resource, so it can be saved with `ResourceSaver`.
