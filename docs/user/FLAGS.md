# Game flags

Flags are the switches and values of a save game: "has the first badge", "can surf", "the rival is
called Hugh", "the bridge is in its third state". Scripts turn them on and off with the commands you
already know (`setflag`, `clearflag`, `setvar`...), the game reads them to decide what the player
may do, and the debug menu shows every one of them so you can change it while you play.

They belong to the save: a new game starts with every flag at its default, and saving keeps them.
Options that belong to the player and the device (volume, text speed, how many Pokémon follow) are
not flags; they are in `OPTIONS.md`.

## The flags Tessera knows

Every flag is still a plain flag or variable of the save, so a script names it as it names any
other. Some come defined, with a label, a section in the debug menu and a default:

| Name | Section | Default | What it does |
|---|---|---|---|
| `FLAG_SYS_B_DASH` | Player | on | The Running Shoes: without it the player cannot run (pokeemerald's name) |
| `FLAG_BADGE01_GET` .. `FLAG_BADGE08_GET` | Badges (Pokémon projects) | off | The eight Unova badges: Basic, Toxic, Insect, Bolt, Quake, Jet, Legend, Wave (pokeemerald's names) |
| `FLAG_CAN_SURF` | Field (Pokémon projects) | on | Surf can be used on the map. Black 2 and White 2 ask for no badge, so it starts on |
| `FLAG_SURF_RUN` | Field (Pokémon projects) | off | Holding the run button while surfing goes twice as fast. Black 2 and White 2 surf at one speed, so it starts off (on in Kuronia projects) |
| `FLAG_NO_ENCOUNTERS` | Field (Pokémon projects) | off | On: walking in grass or surfing never meets wild Pokémon (`WILD_ENCOUNTERS.md`) |
| `VAR_REPEL_STEP_COUNT` | Field (Pokémon projects) | 0 | A number: the steps Repel still lasts; above 0, weaker wild Pokémon stay away |
| `FLAG_SYS_POKEMON_GET`, `FLAG_SYS_POKEDEX_GET`, `FLAG_SYS_DEXNAV_GET`, `FLAG_SYS_TOWN_MAP_GET`, `FLAG_SYS_PC_GET`, `FLAG_SYS_LINK_GET` | Pause menu (Pokémon projects) | on (off in Kuronia projects) | The pause menu's Pokémon, Pokédex, DexNav, Map, PC boxes and Link entries, in a menu scene that names them in its Entry Flags (`START_MENU.md`) |

A flag that is on by default stays on until a script clears it (`clearflag(FLAG_CAN_SURF)`), and the
save remembers that it was cleared.

`special(GetBadgeCount)` (or `specialvar(VAR_X, GetBadgeCount)`) gives how many badges the player
has, in Pokémon projects.

## Example: the gym leader gives the badge and Surf

Make Surf wait for the first badge: in **Project > Project Settings** (with Advanced Settings on)
add `tessera/flags/FLAG_CAN_SURF` as a bool set to off. Then the leader's script gives both:

```
script Cheren_Talk {
    lock
    faceplayer
    if (flag(FLAG_BADGE01_GET)) {
        msgbox("Keep going. Your next badge is in Virbank City.")
    } else {
        msgbox("You've earned this. Take the Basic Badge!")
        setflag(FLAG_BADGE01_GET)
        setflag(FLAG_CAN_SURF)
        msgbox("With it you can surf on the water outside town.")
    }
    release
}
```

Before talking to him, pressing A in front of water does nothing; afterwards the game asks "Would
you like to surf on it?". The same works for anything else: the flag can come from a different
event (a Key Item, a cutscene), and `clearflag(FLAG_CAN_SURF)` takes Surf away again.

## Changing a default

Each defined flag reads its default from the project setting `tessera/flags/<name>` when it exists:
a bool for a switch, a number for a number or a choice, a string for a text. So a game can start
without the Running Shoes (`tessera/flags/FLAG_SYS_B_DASH` = off) or with Surf off as above,
without touching any code. Saves that already changed the flag keep their own value.

## Texts

Besides flags and variables, a save can keep texts, such as a name the player chose:

```
setstringvar(TEXT_RIVAL_NAME, "Hugh")          // stores the text in the save
bufferstringvar(STR_VAR_1, TEXT_RIVAL_NAME)    // copies it to {STR_VAR_1}
msgbox("{TEXT_RIVAL_NAME} is waiting for you.")  // or use it directly in a message
```

Name them `TEXT_*`. A text nobody set is empty.

## The debug menu

Debug menu (F6, or the in-game menu in a debug build) > **Flags**:

- One entry per section (Player, Badges, Field...) with how many switches are on. Inside, every flag
  shows its value; a `*` marks a value that is not the default.
- A switch flips when you choose it.
- A number opens −10, −1, +1, +10, its minimum and maximum, a few values to jump to and "Reset to
  default". Its first row is its name; choose it to read what it does.
- A choice lists its values; the current one says "current".
- A text opens the keyboard with the current text.
- **Reset to default** at the end of each section lists what you changed, one by one or all.
- **Script flags** lists what your scripts set that is not defined: flags that are on, variables and
  texts. They can be changed the same way (variables from 0 to 65535). A flag turned off there
  disappears from the list the next time you open it, since an unset flag is not stored.

## Defining your own

From a `tessera_boot.gd` of your game (any folder under `addons/`), with `static func boot() -> void`:

```gdscript
static func boot() -> void:
	TGameFlags.define_section("GAME_FLAGS_STORY", 50)
	TGameFlags.define_switch(&"FLAG_MET_BIANCA", false, "GAME_FLAG_MET_BIANCA", "GAME_FLAGS_STORY", &"game")
	TGameFlags.define_number(&"VAR_BRIDGE_STATE", 0, 0, 3, "GAME_FLAG_BRIDGE", "GAME_FLAGS_STORY", &"game")
	var weather: Dictionary[int, String] = {0: "GAME_WEATHER_CLEAR", 1: "GAME_WEATHER_RAIN"}
	TGameFlags.define_choice(&"VAR_FORCED_WEATHER", 0, weather, "GAME_FLAG_WEATHER", "GAME_FLAGS_STORY", &"game")
	TGameFlags.define_text(&"TEXT_RIVAL_NAME", "Hugh", "GAME_FLAG_RIVAL", "GAME_FLAGS_STORY", &"game", 7)
```

The texts are keys of your `game.csv` (`TRANSLATIONS.md`). Names follow the scripts: `FLAG_*` for
switches, `VAR_*` for numbers and choices (scripts store 0 to 65535), `TEXT_*` for texts. Your code
reads them with `TGameFlags.flag(&"FLAG_X")`, `number`, `text`, and hears every change with
`TGameFlags.events().changed.connect(...)`.
