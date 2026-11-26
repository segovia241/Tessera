# Event scripts (.pks)

What NPCs say, what happens when you step somewhere, what a map does when you arrive: all of it is
written in `.pks` scripts. The language is [Poryscript](https://github.com/huderlem/poryscript),
the one used by pokeemerald hacks, with pokeemerald's command names; scripts from pokeemerald,
Poryscript examples and scripts written for NoomEngine work almost as they are.

```
script Town_Guard {
    lock
    faceplayer
    if (flag(FLAG_TOWN_HELPED)) {
        msgbox("Thanks again, {PLAYER}.")
    } else {
        msgbox("Will you help me?", MSGBOX_YESNO)
        if (var(VAR_RESULT) == YES) {
            setflag(FLAG_TOWN_HELPED)
            msgbox("Thank you!")
        }
    }
    release
    end
}
```

Every command, with its arguments and whether it is available: `SCRIPTING_REFERENCE.md`. The
message box: `MESSAGE_BOX.md`.

## Getting started

1. **Create the file**: any text file ending in `.pks`, for example `res://maps/town.pks`.
2. **Give it to the map**: add a `TesseraMapScripts` node anywhere under the `TesseraMap` and set
   its **Script File**.
3. **Give a script to a character**: add a `TesseraEvent` node as a child of the `TesseraActor`:
   - **Script Label**: the name of the script (`Town_Guard`). For a script of another file:
     `res://scripts/common.pks:Label`.
   - **Message**: what it says when it has no script (a text or a translation key). Enough for
     most townspeople and signs.
   - **Local Id**: its number for scripts (`applymovement(2, ...)`, `removeobject(2)`). Scripts can
     also use the node's name (`applymovement(Guard, ...)`).
   - **Event Flag**: while this flag is set the character does not come out. `removeobject` sets it.
4. **Play**: talk to the character with A. Compile errors appear in Godot's output with file and
   line (`res://maps/town.pks: line 12: ...`); errors while running too (`town.pks:12: ...`), and
   the script goes on.

A sign or an item on the floor is a `TesseraActor` with no sheet and a `TesseraEvent`; turn off
**Turns To Talker** on it.

**Exporting the game**: `.pks` files are read as plain files. In *Project > Export > Resources >
Filters to export non-resource files* add `*.pks`.

## The language

Poryscript's [README](https://github.com/huderlem/poryscript#poryscript-syntax-how-to-write-scripts)
explains all of it. In short:

- Top level: `script`, `text`, `movement`, `mart`, `mapscripts`, `raw` (pokeemerald assembly as it
  is), `const`.
- Inside a script: commands (`name(arguments)` or just `name`), `if` / `elif` / `else`, `while`,
  `do ... while`, `switch`, `break`, `continue`, labels (`Name:`).
- Conditions: `flag(FLAG_X)`, `var(VAR_X) >= 3`, `defeated(TRAINER_X)`, a command that leaves a
  result (`if (msgbox("Sure?", MSGBOX_YESNO) == YES)`), joined with `&&`, `||`, `!`.
- Texts: `"..."`. Written over several lines, each break is a line and an empty line a new page.
  By hand: `\n` new line, `\p` new page. `format("...")` wraps the text for you (the message box
  also wraps long lines by itself).
- Inline movements: `moves(walk_left * 3, face_down)`.
- Comments: `//` or `#`.

### Flags and variables

Nothing is declared: a flag or a variable exists as soon as a script names it.

| Name | Lasts |
|---|---|
| `FLAG_*`, `VAR_*` | Forever: saved with the game. Variables hold 0 to 65535 |
| `FLAG_TEMP_*`, `VAR_TEMP_*` | Until the map changes |
| `VAR_RESULT`, `VAR_0x8000`..`VAR_0x8015`, `VAR_FACING`, `VAR_LAST_TALKED` | In memory (results of commands) |
| `STR_VAR_1`..`STR_VAR_3` | In memory (text for `{STR_VAR_1}`) |
| `TEXT_*` (`setstringvar`) | Forever: texts saved with the game, `{TEXT_X}` in messages |
| `defeated(TRAINER_X)` | Forever |

From GDScript: `TScript.get_flag("FLAG_X")`, `TScript.set_flag("FLAG_X", true)`,
`TScript.get_var("VAR_X")`, `TScript.set_var("VAR_X", 3)`.

Some flags come defined with a default, a label and a place in the debug menu (the Running Shoes,
badges, Surf), and you can define yours: `FLAGS.md`.

### Text and translations

Texts in a script are shown as written, with `{PLAYER}`, `{STR_VAR_1}` and the codes of
`MESSAGE_BOX.md` (`{PAUSE 30}`, `{COLOR RED}`...). For a game in several languages, write a
translation key of your `game.csv` instead of the sentence: `msgbox("GAME_GUARD_HELLO")`. A text
that is exactly a key is translated (see `TRANSLATIONS.md`); the same goes for the **Message** of
a `TesseraEvent` and for the options of `multichoice`.

## Things that start a script

| What | How |
|---|---|
| Talking to a character | Its `TesseraEvent` |
| Stepping on cells | A `TesseraScriptTrigger` node placed on the first cell: **Script Label**, **Size** in cells, optional **Trigger Var** and **Trigger Value** (run only while the variable has that value) and **Done Flag** (never run once it is set). The script runs with nobody talked to: use `lockall`, not `lock` |
| Arriving at the map | `MAP_SCRIPT_ON_TRANSITION` or `MAP_SCRIPT_ON_LOAD` in a `mapscripts` block: they run at once and whole, with no messages, movements or waits. For setting flags and variables |
| Every frame the player is free | `MAP_SCRIPT_ON_FRAME_TABLE`: rows of `VARIABLE, value { script }`; the first row whose variable has that value runs. The script must change the variable or it runs again. This is where arrival cutscenes go |
| Code | `TScript.run(map, "res://maps/town.pks", "Town_Guard", npc_node)` |

```
mapscripts Town_MapScripts {
    MAP_SCRIPT_ON_TRANSITION {
        setflag(FLAG_TEMP_VISITED)
    }
    MAP_SCRIPT_ON_FRAME_TABLE [
        VAR_TOWN_INTRO, 0 {
            lockall
            msgbox("Welcome to the town!")
            setvar(VAR_TOWN_INTRO, 1)
            releaseall
        }
    ]
}
```

The first `mapscripts` block of the map's file is used, or the one named in **Map Scripts Label**
of the `TesseraMapScripts` node.

While any script runs the player cannot move. `lock` (or `lockall`) also stops the other
characters; `release` lets them go. A script that ends without `release` releases everything by
itself.

## Messages in a script

- `msgbox("text")` prints, waits for a press and **leaves the box open**, as pokeemerald does,
  until the next message, `closemessage`, `release` or the end of the script. If the script goes on
  with a movement, put `closemessage` first.
- `msgbox("text", MSGBOX_NPC)` is `lock`, `faceplayer`, message, `release` in one.
- `msgbox("text", MSGBOX_YESNO)` asks: `VAR_RESULT` is `YES` or `NO`.
- `multichoice(0, 0, "Water|Fire|Grass", FALSE)` asks with a list: `VAR_RESULT` is the option (0,
  1, 2) or `MULTI_B_PRESSED` when cancelled; with `TRUE` it cannot be cancelled.

## Commands that are not there yet

Pokémon, battles, shops, weather, the event camera and a few more are commands of
systems Tessera does not have in the runtime. They compile, and when a script runs one it reports
`the command 'camerafree' is not available` in the output, leaves 0 in `VAR_RESULT` and goes on. A
module that brings the system makes them work. The list is in `SCRIPTING_REFERENCE.md`.

## Adding your own commands

From your game's code, before the scripts run (for example in an `addons/<yours>/tessera_boot.gd`
with `static func boot() -> void`):

```gdscript
TScript.register("healparty", MyCommands.heal_party)
TScript.register_special("OpenShop", MyCommands.open_shop)
TScript.register_constant("MY_CONSTANT", 7)
TMessage.register_placeholder("RIVAL", MyCommands.rival_name)
```

```gdscript
static func heal_party(ctx: TScriptContext, args: PackedStringArray) -> Variant:
	var amount: int = TScript.value(args[0]) if args.size() > 0 else 100
	...
	return null
```

A command returns `null` to go on, a `Callable` that returns `true` when the script may go on (it
is called every frame meanwhile), or `TScriptContext.STOP` to end the script. Inside one:
`ctx.map` is the map, `ctx.target` the character talked to, `ctx.player()` the player,
`ctx.program.text(label)` a text of the file, `ctx.fail("message")` reports an error with its
line. Use static functions rather than lambdas.

## Differences from pokeemerald

- Commands for the GBA's memory, graphics and tiles (`setmetatile`, `loadword`...) do not exist.
  An unknown command is reported with its line and skipped.
- The options of `multichoice` are written in the script (`"A|B|C"`) instead of using a `MULTI_*`
  list of the game.
- Movement steps that need things Tessera does not have (bike tricks, emotes, diagonal walks) are
  accepted and do nothing.
- Long texts wrap and scroll by themselves.
- `warp(MAP_X, ...)`: `MAP_ROUTE_1` is `res://maps/route_1.tscn`, or a `res://` path, or a name
  added to `TScript.maps`. A warp is named by its node (`warp(MAP_HOUSE, FrontDoor)`) or by a cell
  (`warp(MAP_HOUSE, 4, 7)`); a bare warp number does not work.
- `playse(SE_DOOR)` plays `door.ogg` (or `.wav`, `.mp3`) from `res://audio/sfx`; `playbgm(MUS_X)`
  from `res://audio/music`; `playfanfare(name)` from `res://audio/me`. Other folders and names:
  `TScript.sound_dirs`, `TScript.sounds`, and the same for `music` and `fanfares`.
