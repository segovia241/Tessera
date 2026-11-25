# Customizing the battle scene

The battle scene is `addons/tessera_pokebw2/battle/scene/battle_scene.tscn`. Open it in Godot: everything
you see is a real node with sample content (Pokémon silhouettes, HP boxes, the command menu), so
you can move, resize, restyle or replace any part in the editor without touching code. Nothing in
the scene is drawn by code in the editor, and nothing is rebuilt behind your back. To keep the
original intact, duplicate the scene (or make an inherited scene) and edit the copy.

## What is where

| Node | What it is |
|---|---|
| `Stage/Sky`, `Stage/Ground` | The backdrop (two gradients; give them any texture) |
| `Stage/FarPlatform`, `Stage/NearPlatform` | The two platforms |
| `Stage/Singles/FarA`, `Stage/Singles/NearA` | Where the Pokémon stand in a single battle |
| `Stage/Doubles/FarA`, `FarB`, `NearA`, `NearB` | Doubles positions (the `Doubles` node is hidden: click its eye to see and edit it, then hide it again) |
| `Hud/Singles/...Box`, `Hud/Doubles/...Box` | The HP boxes of each position |
| `Hud/MessageBox` | The message line |
| `Hud/CommandMenu` | Fight, Bag, Pokémon, Run (and Back in doubles) |
| `Hud/MoveMenu` | The four moves and the Mega / Z-Move / Dynamax / Tera buttons (hidden; show it to edit) |
| `Hud/TargetMenu` | Target choice in doubles (hidden) |
| `Hud/PartyMenu` | The team, for switching and choosing leads (hidden) |
| `Hud/WaitPanel` | The Cancel button shown while waiting for the other side (hidden) |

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

`sprite_provider.tres` says where battle sprites come from. Set `front_dir` and `back_dir` to
folders with one image per species, named by Showdown id: `pikachu.png`, `charizardmegax.png`,
`pikachu_shiny.png` for shiny ones. Species without an image use the neutral placeholder
silhouette, tinted so different species can be told apart. For other sources (animated sheets,
downloaded art), extend `TBattleSpriteProvider` and override `texture`.

Move types and Max Move names that the battle does not send come from `battle_data.tres`.

## Speed and animations

Select `Presenter` to change how long messages stay (`message_time`), how fast HP bars move
(`hp_time`) or the overall `speed`. The animations (Pokémon coming out, fainting, getting hit,
Mega Evolution, Dynamax, Terastallization...) are simple placeholders in the `Effects` node; to use
your own, give `Effects` a script that extends `TBattleEffects` and override the ones you want.

## Using it

A battle scene is driven by a battle client (see `BATTLES.md`): instance the scene, call
`bind(client)` and listen to `finished(winner)`. Mouse, touch and gamepad all work: A presses,
B goes back, the D-pad moves between buttons.
