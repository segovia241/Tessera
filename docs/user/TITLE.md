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

Every screen has an **Open Sound** and a **Close Sound**, and a **Music** that starts when it opens
(the same track already playing goes on, so a title and its menu can share one). The menu also has
the sounds of its cursor and of a choice (A, a click or a tap), and **Warning Open Sound** and
**Warning Back Sound** for the question before a new game; the title has a **Press Sound**. In a
Kuronia project the title, its menu and the New Game rules play Black 2 / White 2's title music,
looping, with the Options screen's sounds. The music stops when Continue loads the game.

## New Game in Kuronia projects

New Game opens the rules screen (`screens/challenge/`). First the player chooses how to play:
Normal, Nuzlocke or Randomlocke (one card each, `kuronia_challenge_modes.tscn`, a card is
`kuronia_challenge_mode_card.tscn`). Then the rules of that mode show, a tab each: Normal only the
level cap, Nuzlocke its clauses and the level cap, Randomlocke the Nuzlocke's, the randomizer's and
the level cap. B goes back to the modes. Start asks "Begin the adventure?" with the mode and the
rules chosen (`kuronia_challenge_confirm.tscn`); Begin starts the opening, Back returns to the
rules. Everything works by touch: the cards, the tabs, the rows (a touch selects a row, a second
changes it), the A, B and Start hints at the bottom and the question's buttons. The modes are
resources on the screen's root (**Modes**): each names its sections and the switches it turns on
and off (`FLAG_NUZLOCKE`, `FLAG_RANDOMIZER`).

## Saving

Save in the menu on X asks "Would you like to save the game?". When the save belongs to another
game (a new game started over an old save) it warns before overwriting. While saving the buttons
do nothing; then it says who saved the game. There is one save slot by default
(`tessera/save/slots`).

The save screen's scene can show more than the question: in its root's inspector, point **Date
Label** and **Clock Label** at labels for today's date and time, **Place Label** for where the player
is, **Play Time Label**, **Last Saved Group** with its date and clock labels for the save it will
replace, **Save Previews** at nodes of the scene that show the party (a party preview with its
**Slot Pictures**, one per party place), and **Yes Labels** / **No Labels** with their keys to give
the buttons their own words for the question and for the overwrite warning. Anything left empty is
not shown. The Kuronia template's save screen uses all of them.

## Screens of your own

Each of these screens is a scene in your project's `screens/` folder: open it in the editor and
change anything (positions, art, fonts, colours). The behaviour stays the same as long as the
nodes the screen's script uses (shown in the root's inspector) still point at something.
