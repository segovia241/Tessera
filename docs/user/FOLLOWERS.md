# Followers

Characters can walk behind the player in a line, each one stepping onto the tile the one before it
left:

- a **companion**: any character of your map, like the friends who walk with you on the routes of
  Pokémon Black 2 and White 2;
- in Pokémon projects, the **party Pokémon**, like in HeartGold and SoulSilver.

The order is player → companion → first Pokémon → second Pokémon…

## What they do

- They walk at your speed. When you run they walk fast; if they fall two steps behind, they hurry.
- You walk through them (turning back folds the line), they never block you. Other characters
  cannot walk through them.
- Standing still, Pokémon step in place.
- While you surf they hide; when you land they come out beside you, on land.
- When you walk into a connected map they keep their places. After a door or a warp they appear
  behind you.
- Talk to a Pokémon, as in HeartGold and SoulSilver: it turns to you, cries, shows a balloon of how
  it is and says it. Poisoned (poison balloon), burned, paralysed or frozen (worried), asleep or with
  a third of its HP or less ("…"); else by friendship: very high, a heart and a hop; high, happy
  (and a hop) or humming a tune; low, annoyed; otherwise it smiles at you. Talk to the companion:
  its own script.
- At a Pokémon Center, when the nurse takes the party the Pokémon that follow go in; they come out
  behind you when she gives it back, with the party as it is then (a fainted first Pokémon follows
  again once healed).
- A follower's `Spec.script_label` runs a script when you talk to it (the party's run
  `res://addons/tessera_pokebw2/followers/follower.pks:FollowerTalk`, with `followertalk`);
  `TFollowers.withdraw()` and `come_out()` take the line in and bring it out.
- In multiplayer every player sees the other players' followers behind them.

## How many Pokémon

The option **Pokémon following** (Options screen, also in the debug menu under Pokémon) goes from
**None** to **6**; the default is 1. The first Pokémon of the party that have HP and are not eggs
come out, up to that number. A fainted Pokémon stops following; the line updates when the party
changes.

Each species needs an overworld sheet. Tessera ships 36 (Pikachu, Eevee and its evolutions,
Charizard, Garchomp, Lucario, Gengar…). Add your own in
`assets/pokemon/overworld/<species>/normal.png` (and `shiny.png`, `female.png`,
`female_shiny.png` if you have them): the species id in lowercase without spaces or symbols
(`pikachualola`, `mrmime`). A sheet is six square frames in a row (down, down, up, up, left,
left); the right side is the left one mirrored. A species without a sheet does not come out.

## Per map

In the map's properties:

- **Allow Followers** off: nobody follows on this map (small rooms). A persistent companion comes
  back on the next map.
- **Party Followers** (Pokémon projects) off: the Pokémon stay away; the companion still follows.

## The companion, from scripts

```
script Route_Friend {
	lock
	faceplayer
	msgbox("Let's go together!")
	actorpairset(3, TRUE, TRAINER_FRIEND)   // local id 3 follows you, also on other maps
	release
	end
}
```

| Command | What it does |
|---|---|
| `actorpairset(CHARACTER, PERSISTENT, TRAINER)` | The character starts following from where it stands. `PERSISTENT` (`TRUE` by default) keeps it after doors and warps; `FALSE` ends it when you leave its map by a warp. `TRAINER` is who battles at your side. Only one companion at a time |
| `actorpairsetmoveenable(FALSE)` | The companion stands still (for a cutscene); `TRUE` and it catches up |
| `actorpairend(DIR_SOUTH)` | The companion stops following and stays there looking down. Without a direction it moves again as it did before |
| `actorpairgettrid(VAR_RESULT)` | The companion's trainer as a number (0 with no companion) |

The companion is saved with the game. On another map a persistent companion is a copy with the
same sprite sheet, script and message (its sheet must be an image file of your project). Back on its
own map it is the character itself.

From GDScript: `TFollowers.current()` (the line of the map being played), `pair_set(node,
persistent, trainer)`, `pair_end(facing)`, `pair_set_move_enable(on)`, `TFollowers.pair_trainer()`,
`place_all()` (put the line behind the player again after moving the player yourself) and
`refresh()`.

## Your own followers

Any system can add followers after the companion:

```gdscript
static func my_followers(map: TesseraMap) -> Array:
	var spec: TFollowers.Spec = TFollowers.Spec.new()
	spec.key = &"dog"
	spec.sheet_path = "res://assets/characters/dog.png"
	spec.message = "Woof!"
	return [spec]

# in your boot script
TFollowers.register_source(&"my_game.dog", my_followers)
```
