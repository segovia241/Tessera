# Customizing the battle scene

The battle scene is `addons/tessera_pokebw2/battle/scene/battle_scene.tscn`. Open it in Godot: everything
you see is a real node with sample content (Pokémon silhouettes, HP boxes, the command menu), so
you can move, resize, restyle or replace any part in the editor without touching code. Nothing in
the scene is drawn by code in the editor, and nothing is rebuilt behind your back. To keep the
original intact, duplicate the scene (or make an inherited scene) and edit the copy.

## What is where

The scene has two parts. `Stage` is the battlefield (backdrop, platforms, Pokémon): the battle camera
pans and zooms it. `Ui` is a `CanvasLayer` with all the interface in `Ui/Hud`, a 640x360 control:
HP boxes, message box and menus. It never moves with the camera and does not depend on the
project's window size, so what you see in the editor is what the game shows.

| Node | What it is |
|---|---|
| `Stage/Sky`, `Stage/Ground` | The backdrop (two gradients; give them any texture) |
| `Stage/FarPlatform`, `Stage/NearPlatform` | The two platforms |
| `Stage/Singles/FarA`, `Stage/Singles/NearA` | Where the Pokémon stand in a single battle |
| `Stage/Doubles/FarA`, `FarB`, `NearA`, `NearB` | Doubles positions (the `Doubles` node is hidden: click its eye to see and edit it, then hide it again) |
| `Ui/Hud/Singles/...Box`, `Ui/Hud/Doubles/...Box` | The HP boxes of each position |
| `Ui/Hud/MessageBox` | The message line |
| `Ui/Hud/CommandMenu` | Fight, Bag, Pokémon, Run (and Back in doubles) |
| `Ui/Hud/MoveMenu` | The four moves and the Mega / Z-Move / Dynamax / Tera buttons (hidden; show it to edit) |
| `Ui/Hud/TargetMenu` | Target choice in doubles (hidden) |
| `Ui/Hud/PartyMenu` | The team, for switching and choosing leads (hidden) |
| `Ui/Hud/WaitPanel` | The Cancel button shown while waiting for another player (hidden); never against the game |

"Near" is always the player's own side, "Far" the opponent, whichever seat the player has.

## Moving the Pokémon

Each position (`FarA`, `NearA`...) is a marker: the Pokémon's feet go on it. Drag the marker to
move the Pokémon; select its `Sprite` child to change its size (`scale`) or flip it. Its
`hp_box` property (in the inspector) says which HP box shows that Pokémon, so you can move the box
anywhere or point it at another one.

## Changing the look

- Colors, borders, corner radius and font sizes come from `battle_theme.tres`. Open it in the
  Theme editor: each part uses a named style (`BattleHpBox`, `BattleCommandFight`,
  `BattleMoveButton`, `BattleHpBarLow`...). Change one and every node using it follows.
- Type colors (move buttons, Tera badges), status colors and when the HP bar turns yellow or red
  are in `battle_style.tres`.
- The HP boxes, move buttons and party buttons are their own scenes (`hp_box_player.tscn`,
  `hp_box_foe.tscn`, `move_button.tscn`, `party_button.tscn`): edit them once and every copy
  changes. You can delete parts you do not want (for example the gender or the HP numbers); the
  box simply skips them. To add your own parts, keep the node names the inspector properties
  point to.
- Texts are translation keys (`BATTLE_COMMAND_FIGHT`...) from the runtime translations, so they
  follow the player's language.

## Pokémon sprites

Pokémon are animated with the Black 2 / White 2 sheets that come with the Pokémon template, in
`assets/bw2/pokemon/animated/<species>/`. Each species has its own folder named by its Showdown id
(`pikachu`, `charizardmegax`, `charizardgmax`...) with:

- `front.png` (seen by the player, the opponent's side) and `back.png` (the player's own side);
- optional `front_shiny.png`, `back_shiny.png`, `front_female.png`, `front_female_shiny.png`...;
- `front.json` and `back.json`: how each side is cut and played. All variants of a side share it.

```json
{"fps": 60, "frame_size": [52, 46], "columns": 7, "frame_count": 47, "origin": [16, 47],
 "sequences": [{"loop": true, "loop_start": 0, "frames": [[0, 6], [1, 6], [2, 6]]}]}
```

The sheet is a grid of `frame_size` cells, `columns` per row, numbered left to right and top to
bottom. `frames` is the animation: each `[cell, ticks]` stays on screen `ticks` sixtieths of a
second, and the list loops from `loop_start`. Without a `.json`, the sheet is cut in 160 px squares
shown one every 0.12 seconds (an image that is not a multiple of 160 is a single frame).

To add a species, create its folder with at least `front.png` and `back.png` (and their `.json`
if you have them). Forms use the form's id (`rotomwash`, `charizardmegay`); when a form has no
folder, the base species is used. Species without any sheet show a neutral silhouette, tinted so
different species can be told apart. The Pokémon's feet go on the slot marker whatever the size of
the sheet; every sheet is shown at twice its size times the scale of the slot's `Sprite` node, the
same for every species of that side, so big Pokémon stay bigger than small ones and every pixel
has the same size. No sprite is ever resized to fit. Each Pokémon has a
shadow (the `Shadow` child of `Sprite`): change its `scale`, `skew` or color there.

Party icons come from `assets/bw2/pokemon/icons/<species>.png` (two square frames side by side).

`sprite_provider.tres` lists the folders searched (`animated_dirs`, `icon_dirs`). It can also use
still images: set `front_dir` and `back_dir` to folders with one image per species (`pikachu.png`,
`pikachu_shiny.png`). For other sources, extend `TBattleSpriteProvider` and override `sheet`.

Move types and Max Move names that the battle does not send come from `battle_data.tres`.

## Sounds

Every sound of the scene is a property you can swap in the Inspector, with any `AudioStream`
(`.ogg` is best; cut the silence at its start so it plays on the frame of the hit):

- **Hits**, on `Presenter`: `hit_sound` (normal effectiveness), `hit_super_sound` (super
  effective), `hit_weak_sound` (not very effective). A critical hit sounds by its effectiveness,
  as in the games. The ones it brings are in `addons/tessera_pokebw2/audio/se/` (`hit_normal.ogg`,
  `hit_super.ogg`, `hit_weak.ogg`): replace those files to change them for every battle, or point
  the properties at your own.
- **HP bar filling**, on `Presenter`: `heal_sound`.
- **Poké Balls and fainting**, on `Effects`: `ball_throw_sound`, `ball_open_sound`,
  `ball_close_sound`, `ball_bounce_sound`, `ball_shake_sound`, `ball_caught_sound`, `faint_sound`,
  and `land_sounds` (a Pokémon landing: under 50 kg, from 50 kg, from 150 kg).

The music and fanfares of wild battles (capture, escape, level up, victory) are not in the scene:
see [WILD_BATTLE.md](WILD_BATTLE.md).

## Speed and animations

Select `Presenter` to change how long messages stay (`message_time`), how fast HP bars move
(`hp_time`) or the overall `speed`. Most animations (Pokémon coming out, fainting, getting hit,
Terastallization...) are simple placeholders in the `Effects` node; to use your own, give `Effects`
a script that extends `TBattleEffects` and override the ones you want.

Mega Evolution and Dynamax have full transitions. Before your own Pokémon Mega Evolves or
Dynamaxes, a band with the trainer's portrait slides in and the trainer says two lines; then the
stage goes dark and the transition plays. A Dynamaxed Pokémon keeps a red outline and small
electric clouds over its head until it returns to its normal size.

Kyogre and Groudon revert to their primal forms by themselves when they enter holding their orb,
and Rayquaza Mega Evolves without a Mega Stone, so none of them shows the Key Stone lines: the
Primal Reversions play straight away and Rayquaza's trainer only says the wish line. Each of the
three has its own colours (`effects/primal_kyogre_effect.tscn`,
`effects/primal_groudon_effect.tscn`, `effects/mega_rayquaza_effect.tscn`), and Kyogre and Groudon
show their primal icon when the light bursts (`symbol_texture`). `Effects` lists them in
`species_scenes` by species id; add an entry to give another species its own transition.

When rain, harsh sunlight, a sandstorm or hail starts, the battle plays Black 2 / White 2's
animation for it before the message. Snow uses hail's, and the primal weathers use rain's and
sun's. `Effects` lists which animation each weather plays in `weather_effects` (remove an entry to
play none) and where and how big it is drawn in `weather_center` and `weather_px_per_unit`.

Trick Room, Wonder Room and Magic Room play Black 2 / White 2's animation: the stage turns into
the room's grid for a moment, with the Pokémon standing on it. Electric, Grassy, Misty and Psychic
Terrain play the same way, each with its own animated background. `Effects` lists the
scene of each in `field_scenes` (`effects/field/*.tscn`): open one to change its background,
colours, times or sounds, or add an entry to give another field effect its own scene.

- **Change the look**: open `effects/mega_effect.tscn` or `effects/dynamax_effect.tscn` and edit
  the colours, times, counts and sounds in the inspector. `Effects` points to them in
  `mega_scene` and `dynamax_scene`; clear one to get the short placeholder back.
- **Change the trainer's band**: open `effects/mega_cutin.tscn` or `effects/dynamax_cutin.tscn`,
  move `Band` and set `trainer_texture` (tick `upper_half` to use a whole trainer sprite).
  `Presenter` points to them in `mega_cutin_scene` and `dynamax_cutin_scene`.
- **Change what the trainer says**: `Presenter` lists translation keys in `mega_call_keys`,
  `dynamax_call_keys` and `gigantamax_call_keys` (one message each). Empty a list to skip the
  presentation.

## Camera

The `Camera` node moves the stage like Black 2 / White 2's battle camera: each move zooms and pans
as in the game (to the attacker for Work Up, to the target for Tackle, wide for Surf in doubles),
the HP boxes and the message line hide while a move's animation plays, the command menu frames the
active Pokémon and, if the player waits, the camera slowly wanders. Only the stage moves; the HP
boxes, menus and message line never do. The framings are in `camera/camera_shots.tres`: open it and
change a shot's `focus` (the stage point at the centre of the screen) or `zoom`. `Camera`'s
`bounds` is the area the backdrop covers: if you replace `Sky` and `Ground` with your own art, make
it cover that rectangle (or change `bounds`). Untick `enabled` to keep the stage still.

## Using it

A battle scene is driven by a battle client (see `BATTLES.md`): instance the scene, call
`bind(client)` and listen to `finished(winner)`. Mouse, touch and gamepad all work: A presses,
B goes back, the D-pad moves between buttons.
