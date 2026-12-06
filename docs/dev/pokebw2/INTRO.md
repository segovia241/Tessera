# New Game: Professor Juniper's introduction

New Game (the title menu, `TTitleMenu`, which offers only New Game and Options while there is no
save) opens what `tessera/game/start` names; projects made from the Pokémon template set it to
`bw2_intro` (`module.gd`'s `SETTINGS`, written by `TProjectService.create_project`).

`TBw2IntroScreen` (`addons/tessera_pokebw2/intro`, scene `bw2_intro_screen.tscn`, ejected to the
project's `screens/`) follows B2W2's `intro_script.c` with the `game_start` texts: from black, the
greeting; she steps aside, throws a Poké Ball (her MCSS animation 2) and Cinccino comes out in a white
flash with its cry; the talk about Pokémon; "Are you a boy? Or a girl?" with the gender screen (the
save's variable `player_gender`: 0 boy, 1 girl); her name question and the name input ("Your name is
X?", until Yes); the farewell; then `start_map` (the truck), or `fallback_map` when the game has no `start_map`
(`start_map_path()`; empty by default). Kuronia's projects use its own `screens/intro/kuronia_intro_screen.tscn`
(an instance of this scene): `start_map` Pueblo Farol (`res://maps/trailer_town.tscn`, the player where
that map places it, in its square), `fallback_map` the truck.

`TBw2McssSprite` draws her: the MCSS (cells, cell animations with rotation, scale and translation,
multi-cells and their animations) of `res/graphics/intro/professor.*`, exported by
`tools/pokebw2/import_intro_art.py` with the top screen's background. Cinccino is Pokémon Essentials'
front sprite. The rival's name, the bottom screen's band and the intro music are not done.

`TBw2PlayerLook` gives a girl Rosa's sheets on every map (each sheet named with `nate` swapped for
`rosa`).
