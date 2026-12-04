# Title, title menu and saving

A new project starts on its title screen. Pressing a button there opens the title menu:
Continue (only when there is a saved game), New Game and Options. In the game, the menu on X
has Save.

## Where New Game goes

Project Settings → `tessera/game/start`: the scene New Game changes to (new projects:
`res://maps/start_map.tscn`), or the id of a screen to open first (for example `gender_select`
when the game asks the player's gender and name before the first map).

The project's main scene is `res://addons/tessera_runtime/screens/title/title_boot.tscn`. To skip
the title while testing a map, run that map's scene (F6) instead of the project (F5).

## Changing the title

The title is a scene with an `AnimationPlayer` holding these animations:

- `intro`: logos and the opening cinematic. Any button skips it.
- `title_enter`: how the title appears. A button skips it.
- `title`: the title waiting for a button. Make it loop.
- `title_leave`: played after the button (a fade), then the title menu opens.
- `RESET`: the starting state, applied before each of the others.

Edit them like any animation: move the art, change the timing, add an audio track for music.
On the screen's root, `idle_seconds` replays the intro after that many seconds on the title (0
never does), and `next_screen` is what opens after the button. A title whose menu is drawn over
it (the menu scene's root with `opaque` off) names in `return_animation` what plays when that menu
is cancelled (bringing back what `title_leave` hid); left empty, `title_enter` plays again.

Pokémon projects use the Pokémon Emerald title (copyright, intro scenes and title, without
music). Its art is in the project's screens folder; replace any image there.

## Title menu

The menu lists Continue, New Game and Options. Continue shows what the save holds: the player's
name, the place, the play time and the player's sprite (and the party in Pokémon projects).
Starting a new game while a save exists asks first. B goes back to the title.

## Saving

Save in the menu on X asks "Would you like to save the game?". When the save belongs to another
game (a new game started over an old save) it warns before overwriting. While saving the buttons
do nothing; then it says who saved the game. There is one save slot by default
(`tessera/save/slots`).

## Screens of your own

Each of these screens is a scene in your project's `screens/` folder: open it in the editor and
change anything (positions, art, fonts, colours). The behaviour stays the same as long as the
nodes the screen's script uses (shown in the root's inspector) still point at something.
