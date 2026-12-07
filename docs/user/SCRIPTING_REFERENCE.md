# .pks script reference

Every command of the event scripts, how its arguments are read, and its status:

- **yes**: works in every Tessera game.
- **stub**: compiles, but needs a system the runtime does not have. Running it reports
  `the command '...' is not available`, leaves 0 in `VAR_RESULT`, and the script goes on. A module
  (or your game) makes it work with `TScript.register`.

Introduction: `SCRIPTING.md`. `[...]` marks an optional argument; "waits" means the script stops
there until the thing ends.

## How arguments are read

| Kind | Read as |
|---|---|
| Name | Flags, variables, labels, trainers: as written (`FLAG_X` is the flag "FLAG_X") |
| Number | In this order: a variable (`VAR_X`, or `0x4000`-`0x40FF`, `0x8000`-`0x8015`) gives its value; `12`, `-3`, `0x1F`; a known constant; an expression with `+ - * / % & \| ^ ~ << >>` and parentheses (`VAR_BASE + 2`); any other name counts as 0 and gives a warning |
| Literal number | The same, but a variable name is not read as a variable (the value of `setvar` and `addvar`) |
| Text | A `"..."` (the compiler turns it into a label) or the label of a `text` block |
| Character | A Local Id (`2`, or a `const`), `OBJ_EVENT_ID_PLAYER` (255) for the player, a variable holding one of them (`VAR_LAST_TALKED`), or the name of the character's node |

Constants that come with Tessera: `MSGBOX_NPC` 2, `MSGBOX_SIGN` 3, `MSGBOX_DEFAULT` 4,
`MSGBOX_YESNO` 5, `MSGBOX_AUTOCLOSE` 6; `YES` 1, `NO` 0, `TRUE` 1, `FALSE` 0; `DIR_SOUTH` 1,
`DIR_NORTH` 2, `DIR_WEST` 3, `DIR_EAST` 4; `FADE_FROM_BLACK` 0, `FADE_TO_BLACK` 1,
`FADE_FROM_WHITE` 2, `FADE_TO_WHITE` 3; `B_OUTCOME_WON` 1, `LOST` 2, `DREW` 3, `RAN` 4, `CAUGHT`
7; `OBJ_EVENT_ID_PLAYER` / `LOCALID_PLAYER` 255; `MULTI_B_PRESSED` 127; `MALE` 0, `FEMALE` 1;
`SPEED_NORMAL` 0, `SPEED_SLOW` 1, `SPEED_FAST` 2, `SPEED_FASTER` 3; `AXIS_X_FIRST` 0,
`AXIS_Y_FIRST` 1. Add yours with `TScript.register_constant`, or with `const X = 3` in the file.

## Flow

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `end` | | yes | Ends the script (and releases what it did not release) |
| `return` | | yes | Goes back from the last `call`; with none, ends |
| `goto` | LABEL | yes | Jumps |
| `call` | LABEL | yes | Jumps and comes back at `return` (20 deep at most) |
| `goto_if_set`, `goto_if_unset` | FLAG, LABEL | yes | Jumps if the flag is, or is not, set |
| `call_if_set`, `call_if_unset` | FLAG, LABEL | yes | The same with call |
| `compare` | A, B | yes | Compares two numbers for the commands below |
| `compare_var_to_value` | VAR, LITERAL | yes | The same; the second is a literal number |
| `compare_var_to_var` | VAR, VAR | yes | The same as `compare` |
| `goto_if_lt`, `_le`, `_eq`, `_ne`, `_gt`, `_ge` | LABEL, or A, B, LABEL | yes | Jumps by the last compare, or compares A and B first |
| `call_if_lt` ... `call_if_ge` | the same | yes | With call |
| `goto_if`, `call_if` | CONDITION, LABEL | yes | Condition 0 lt, 1 eq, 2 gt, 3 le, 4 ge, 5 ne against the last compare |
| `switch` | VALUE | yes | `VAR_0x8000` = VALUE |
| `case` | VALUE, LABEL | yes | Jumps if `VAR_0x8000` equals VALUE |
| `delay` | FRAMES | yes | Waits (60 frames per second) |
| `nop`, `nop1`, `waitstate` | | yes | Nothing |

You rarely write these: `if`, `while`, `switch` and `break` become them.

## Flags, variables, trainers

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `setflag`, `clearflag` | FLAG | yes | Sets, clears |
| `checkflag` | FLAG | yes | For `goto_if_eq` (equal when set) |
| `setvar` | VAR, LITERAL | yes | VAR = number |
| `addvar` | VAR, LITERAL | yes | Adds |
| `subvar` | VAR, NUMBER | yes | Subtracts (a variable name is read) |
| `copyvar` | VAR, VAR | yes | Copies |
| `setorcopyvar` | VAR, NUMBER | yes | Copies a variable or sets a number |
| `random` | N | yes | `VAR_RESULT` = 0 to N-1 |
| `checktrainerflag` | TRAINER | yes | For `goto_if` (equal when defeated) |
| `settrainerflag`, `cleartrainerflag` | TRAINER | yes | Marks defeated, not defeated |

| `setstringvar` | TEXT_X, TEXT | yes | Tessera: stores a text in the save (`{TEXT_X}` in messages shows it) |
| `bufferstringvar` | STR_VAR_N, TEXT_X | yes | Tessera: copies a saved text to `{STR_VAR_N}` |

Variables wrap at 16 bits: 65535 + 1 is 0. A flag, variable or text defined in `TGameFlags` that
the save never set reads as its default (some start on, such as `FLAG_SYS_B_DASH` and
`FLAG_CAN_SURF`); see `FLAGS.md`.

## Items and money

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `giveitem`, `finditem`, `additem`, `removeitem`, `checkitem`, `checkitemspace`, `addmoney`, `removemoney`, `checkmoney` | ITEM[, N] or AMOUNT | yes | The bag and the money; arguments and messages in `INVENTORY.md`. `giveitem` and `finditem` make the player hold the item up while the message prints, when the game has an item pose (`FIELD_ANIMATIONS.md`) |

## Messages and choices

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `msgbox` | TEXT[, TYPE] | yes | Waits. `MSGBOX_DEFAULT` (or no type): prints, waits for a press and leaves the box open until the next message, `closemessage`, `release` or the end. `MSGBOX_NPC`: lock, faceplayer, message, release. `MSGBOX_SIGN`: lockall, message, releaseall. `MSGBOX_YESNO`: message, then Yes/No into `VAR_RESULT` (cancel is No). Others: a message that closes on the press |
| `message` | TEXT | yes | Opens a message that stays open; does not wait |
| `waitmessage` | | yes | Waits until the message is printed |
| `closemessage` | | yes | Closes the message |
| `waitbuttonpress` | | yes | Waits for A or B (or a tap on the box) |
| `yesnobox` | [X, Y] | yes | Yes/No into `VAR_RESULT` (X and Y are not used) |
| `multichoice` | X, Y, OPTIONS, IGNORE_B | yes | A list into `VAR_RESULT` (index from 0; `MULTI_B_PRESSED` on cancel unless IGNORE_B is TRUE). OPTIONS is a text: `"Water\|Fire\|Grass"`, or one per line. X and Y are not used |
| `multichoicedefault` | X, Y, OPTIONS, CURSOR, IGNORE_B | yes | The same with the cursor on CURSOR |
| `bufferstring` | STR_VAR_N, TEXT | yes | Stores a text for `{STR_VAR_N}` |
| `buffernumberstring` | STR_VAR_N, NUMBER | yes | Stores a number as text |
| `msgstyle` | NAME | yes | Tessera: the next messages of the script use the style registered with that name (`""` goes back) |
| `bufferspeciesname` | STR_VAR_N, SPECIES | stub | Name of a species |
| `bufferitemname` | STR_VAR_N, ITEM | yes | Name of an item (`INVENTORY.md`) |

## Characters

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `lock` | | yes | Stops the other characters and waits until the player and the one talked to stand still |
| `lockall` | | yes | The same, stopping everyone |
| `release`, `releaseall` | | yes | Lets them move, ends the talk, closes a message left open |
| `faceplayer` | | yes | The character talked to looks at the player |
| `applymovement` | CHARACTER, MOVEMENT | yes | Starts movement steps (a `movement` block or `moves(...)`). Does not wait |
| `waitmovement` | CHARACTER or 0 | yes | Waits for that character's steps (0: everyone's) |
| `turnobject` | CHARACTER, DIR_X | yes | Turns |
| `setobjectxy` | CHARACTER, X, Y | yes | Puts it on that cell |
| `removeobject` | CHARACTER | yes | Takes it off the map and sets its Event Flag |
| `addobject` | LOCALID[, MAP] | yes | Brings back a character removed or kept away by its flag; the flag is left alone |
| `showobjectat`, `hideobjectat` | LOCALID[, MAP] | yes | Shows or hides it without removing it. A MAP that is not this one does nothing |
| `showobject`, `hideobject` | CHARACTER | yes | Tessera: the same, by any way of naming a character |
| `walkto` | CHARACTER, X, Y[, AXIS[, SPEED]] | yes | Tessera: walks to the cell, sideways first (`AXIS_X_FIRST`) or up and down first; no detours. Does not wait |
| `approachplayer` | CHARACTER[, SPEED] | yes | Tessera: walks next to the player and looks at them. Does not wait |
| `faceobject` | A, B | yes | Tessera: A looks at B |
| `faceeachother` | A, B | yes | Tessera: they look at each other |
| `actorpairset` (`ActorPairSet`) | CHARACTER[, PERSISTENT[, TRAINER]] | yes | The character becomes the companion and follows the player from where it stands. PERSISTENT (`TRUE` by default) keeps it after a warp. TRAINER names who battles at the player's side. Fails when a companion already follows (`docs/user/FOLLOWERS.md`) |
| `actorpairend` (`ActorPairEnd`) | [DIR_X] | yes | The companion stops following and stays where it is, looking that way and standing still; without a direction it moves again as before it followed |
| `actorpairsetmoveenable` (`ActorPairSetMoveEnable`) | TRUE or FALSE | yes | FALSE: the companion stands still (for a cutscene); TRUE: it catches up |
| `actorpairgettrid` (`ActorPairGetTrID`) | [VAR] | yes | Puts the companion's trainer in VAR (`VAR_RESULT`): its number, or the value of its constant; 0 without a companion or for a name that is no constant |
| `playerpose` | NAME | yes | Tessera: the player plays the pose NAME (`field_move`, `item_use`) and the script waits until it holds its last frame. Skipped when the player has no sheet for it (`FIELD_ANIMATIONS.md`) |
| `itemuseanim` | ITEM | yes | Tessera: the player holds ITEM up with its icon over the head; waits until the pose holds |
| `playerposeend` | | yes | Tessera: the walking frames come back and the icon goes |
| `fieldmoveanim` | SLOT | Pokémon | Tessera: the whole field move animation with the party Pokémon in SLOT (0 first): the player's pose, the cut-in with the Pokémon, the walking frames again. Waits |
| `playhmcutineffect` (`PlayHMCutInEffect`) | SLOT | Pokémon | Only the cut-in with the party Pokémon in SLOT, as B2W2's command. Waits |
| `emote` | CHARACTER, EMOTE_X[, WAIT] | stub | Emotion bubble |

### Movement steps

For `applymovement`, `moves(...)` and `movement` blocks. `* N` repeats a step. Steps ignore walls
and other characters, as in pokeemerald.

| Steps | What they do |
|---|---|
| `walk_down/up/left/right` | One cell, 16 frames |
| `walk_slow_*` | 31 frames |
| `walk_fast_*`, `player_run_*` | 8 frames |
| `walk_faster_*` | 4 frames |
| `slide_*` | 2 frames |
| `ride_water_current_*` | 6 frames |
| `walk_in_place_*`, `walk_in_place_slow_*`, `_fast_*`, `_faster_*` | Steps on the spot facing that way (16, 32, 8, 4 frames) |
| `jump_*` | Jumps one cell |
| `jump_2_*` | Jumps two cells |
| `jump_in_place_*` | Jumps on the spot; `jump_in_place_down_up` ends facing the second direction |
| `jump_special_*` | The slow hop of getting in and out of water |
| `face_down/up/left/right` | Turns |
| `face_player`, `face_away_player`, `face_original_direction` | Turns to the player, away, or as it was placed |
| `delay_1`, `delay_2`, `delay_4`, `delay_8`, `delay_16` | Waits frames |
| `set_invisible`, `set_visible` | Hides, shows |
| `lock_facing_direction`, `unlock_facing_direction` | Keeps looking the same way while walking |

Accepted and ignored (no counterpart yet): `emote_*`, `walk_diag_*`, `walk_slow_diag_*`, `acro_*`,
`*_affine*`, `levitate`, `stop_levitate`, `fly_*`, `figure_8`, `nurse_joy_bow`, `reveal_trainer`,
`rock_smash_break`, `cut_tree`, `show_reflection`, `hide_reflection`, `disable_anim`,
`restore_anim`, `lock_anim`, `unlock_anim`, `start_anim_in_direction`, `set_fixed_priority`,
`clear_fixed_priority`, `init_affine_anim`, `clear_affine_anim`,
`enable_jump_landing_ground_effect`, `disable_jump_landing_ground_effect`, `destroy_extra_task`.
Any other name is reported and skipped. `applymovement(OBJ_EVENT_ID_CAMERA, ...)` reports that the
camera object is not available.

## Screens

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `openscreen` | SCREEN | yes | Tessera: opens the game screen registered as SCREEN (`"party"`, `"bag"`, `"options"`, `"save"`...; `docs/dev/GAME_SHELL.md`) with the map in `args.map`, and waits until it closes. `VAR_RESULT`: the screen's result when it is a number, 1 for another result, 0 when cancelled |
| `nameplayer` | | yes | Tessera: the text entry for the player's name; keeps what is written (`{PLAYER}`). Waits. `VAR_RESULT` 1 when a name was given |
| `namebox` | TEXT_X | yes | Tessera: the text entry for a PC box name, starting from the saved text TEXT_X, and keeps it there. Waits |
| `placename` | [TEXT] | yes | Tessera: the place name banner with TEXT, or with the map's place name. Does not wait |

## Pokémon

In Pokémon projects (the `pokebw2` module); stubs without it.

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `givemon` | SPECIES, LEVEL[, ITEM] | Pokémon | Adds a new Pokémon (`SPECIES_MARILL`, `marill` or `"Marill"`) holding ITEM to the party. `VAR_RESULT` 0 when it joined, 2 when there was no room (there is no PC yet) |
| `getpartysize` | | Pokémon | `VAR_RESULT` = how many Pokémon the party has |
| `teachmove` | SLOT, MOVE[, FORGET] | Pokémon | The party Pokémon in SLOT (0 first) learns MOVE (`MOVE_SURF`) when it has room; with four moves it forgets the move in FORGET (0..3) when given, else learns nothing. `VAR_RESULT` 1 when learned |
| `getseason` | [VAR] | Pokémon | The world's season (0 spring, 1 summer, 2 autumn, 3 winter; `SEASON_SPRING`...) into VAR (`VAR_RESULT`) |
| `setseason` | SEASON | Pokémon | Makes it the world's season at once, without a banner; the next arrival through a warp at a seasonal map moves it to the clock's with the season banner |
| `resetseason` | | Pokémon | The world's season becomes the clock's |
| `seasonbanner` | | Pokémon | Shows the season banner of the world's season and waits until it ends |
| `setdexseen`, `setdexcaught` | SPECIES | Pokémon | Marks the species seen, or caught (owned) in the Pokédex |
| `checkdexseen`, `checkdexcaught` | SPECIES | Pokémon | `VAR_RESULT` 1 when the species is seen, caught |
| `getdexseen`, `getdexcaught` | [VAR] | Pokémon | How many species are seen, caught, into VAR (`VAR_RESULT`) |
| `setlevelcap` | LEVEL | Pokémon | Tessera: the party's Pokémon may not grow past LEVEL (battle experience, Exp. Share, Rare Candy, Exp. Candies) |
| `clearlevelcap` | | Pokémon | Tessera: no level cap |
| `getlevelcap` | [VAR] | Pokémon | Tessera: the level cap (0 none) into VAR (`VAR_RESULT`) |

Special `ChangePokemonNickname` (Pokémon): the text entry for the nickname of the party Pokémon in
`VAR_0x8004`; waits.

## Sound, music, screen

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `playse` | SE_X | yes | Plays a sound effect (`SE_DOOR` is `res://audio/sfx/door.ogg`, or a name in `TScript.sounds`, or a `res://` path) |
| `waitse` | | yes | Waits until it ends |
| `playbgm` | MUS_X, SAVE | yes | Switches to that music at once (SAVE is kept for compatibility) |
| `savebgm` | MUS_X | yes | Remembers it without playing |
| `fadenewbgm` | MUS_X | yes | Switches to that music (no crossfade yet) |
| `fadedefaultbgm` | | yes | Back to the map's music (silence when the map has none) |
| `fadeoutbgm` | SPEED | yes | Fades the music out and waits (1 second divided by SPEED) |
| `fadeinbgm` | SPEED | yes | Brings it back |
| `playfanfare` | NAME | yes | Plays a fanfare from `res://audio/me` with the music paused |
| `waitfanfare` | | yes | Waits until it ends |
| `fadescreen` | FADE_X | yes | Fades the screen to or from black or white (0.3 s) and waits. It stays as you leave it |
| `fadescreenspeed` | FADE_X, SPEED | yes | The same, faster the higher the speed |
| `playmoncry` | SPECIES, MODE | Pokémon projects | Plays a Pokémon's cry (SPECIES_X, a name, or a variable with a dex number; MODE: `CRY_MODE_*`, the faint mode lower) |
| `waitmoncry` | | Pokémon projects | Waits until it ends |

## Weather

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `setweather` | WEATHER_X | yes | Keeps a weather for `doweather` (Tessera's names: `WEATHER_RAIN`, `WEATHER_SNOW`, `WEATHER_HARSH_SUN`…, and pokeemerald's: `WEATHER_SUNNY_CLOUDS`, `WEATHER_RAIN_THUNDERSTORM`…) |
| `doweather` | | yes | Shows it, fading over the map's weather fade time |
| `resetweather` | | yes | Keeps the map's own weather again (shown with `doweather`) |

A map starts with its properties' weather; a script's lasts until the player goes to another map.

## Cutscene camera and balloons

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `camerafree` | | yes | The view stops following the player and stays where it is |
| `cameramoveto` | X, Y[, SPEED] | yes | Glides to the middle of a cell (SPEED: cells per second, 3.75 by default) |
| `cameramovetoxy` | X, Y[, SPEED] | yes | Glides to a map pixel |
| `cameramoveby` | DX, DY[, SPEED] | yes | Glides by cells |
| `camerawait` | | yes | Waits until it gets there |
| `camerabind` | ID | yes | Follows that character (the player gives the view back) |
| `camerareturn` | [SPEED] | yes | Glides back to the player and gives it the view |
| `camerashake` | POWER, FRAMES | yes | Shakes the view POWER pixels for FRAMES ticks |
| `emote` | ID, EMOTE_X | Pokémon projects | A balloon over a character for a second (`EMOTE_EXCLAMATION`, `EMOTE_QUESTION`, `EMOTE_HEART`, `EMOTE_MUSIC`, `EMOTE_ELLIPSIS`, `EMOTE_ANGRY`, `EMOTE_HAPPY`, `EMOTE_SMILE`, `EMOTE_ANNOYED`, `EMOTE_WORRIED`, `EMOTE_POISON`, `EMOTE_SMALL_EXCLAMATION`) and waits |

## Travel

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `warp` | MAP[, WARP \| X, Y \| WARP, X, Y] | yes | Fades and goes to another map: to the warp node of that name, to a cell, or where the map has its player. Plays `SE_EXIT` if there is one. The script ends |
| `warpsilent` | the same | yes | Without the sound |
| `warpteleport` | the same | yes | As `warp` |
| `setrespawn` | [MAP, X, Y[, DIR[, NURSE]]] | stub | Where the player comes back after losing |

## Specials

| Command | Arguments | Status | What it does |
|---|---|---|---|
| `special` | NAME | yes | Calls a special |
| `specialvar` | VAR, NAME | yes | The same, storing what it returns |

| Special | Status | What it does |
|---|---|---|
| `GetPlayerFacingDirection` | yes | Returns `DIR_*` |
| `GetBadgeCount` | Pokémon projects | How many of `FLAG_BADGE01_GET`..`FLAG_BADGE08_GET` are set (`FLAGS.md`); a stub without the module |
| `HealPlayerParty`, `RecargarTeraorbe`, `ShowPokemonStorageSystemPC`, `GetBattleOutcome` | stub | Party, PC, battles |
| `SpawnCameraObject`, `RemoveCameraObject` | yes | pokeemerald's camera object: `camerafree`, and the view back to the player at once |

Add yours with `TScript.register_special`.

## Stubs: commands that wait for their system

| System | Commands |
|---|---|
| Battles | `trainerbattle_single`, `trainerbattle_two_trainers`, `trainerbattle_no_intro`, `setwildbattle`, `dowildbattle`, `raidbattle` |
| Pokémon | `setmonexp`, `setmonexpleft`, `choosestarter`, `checkpartymove`, `bufferspeciesname` (and `givemon`, `getpartysize`, `teachmove`, `playmoncry`, `waitmoncry`, `emote` without the Pokémon module) |
| Shops | `pokemart` |
| Seasons | `getseason`, `setseason`, `resetseason`, `seasonbanner` without the Pokémon module |
| Other | `setrespawn`, `dofieldeffect`, `waitfieldeffect` |

`mart Name { ITEM_X ... }` blocks compile, and a command can read one with
`ctx.program.mart("Name")`.

## Map scripts

`mapscripts` is a table, not a command (see `SCRIPTING.md`). `MAP_SCRIPT_ON_TRANSITION` and
`MAP_SCRIPT_ON_LOAD` run at once when the map starts; `MAP_SCRIPT_ON_FRAME_TABLE` rows run as
normal scripts. The other pokeemerald types (`ON_RESUME`, `ON_WARP_INTO_MAP_TABLE`,
`ON_RETURN_TO_FIELD`, `ON_DIVE_WARP`) compile and are not run.

## GDScript

| Call | What it does |
|---|---|
| `TScript.load_program(path, reload = false) -> TPksProgram` | Compiles a file (once); `error` holds a compile error |
| `TScript.run(map, path, label, target = null) -> TScriptContext` | Runs a script on a map |
| `TScript.get_flag` / `set_flag`, `get_var` / `set_var`, `get_text` / `set_text`, `trainer_defeated` / `set_trainer_defeated` | Flags, variables, texts, trainers |
| `TGameFlags.define_switch`, `define_number`, `define_choice`, `define_text` | Names, defaults, labels and debug menu sections of flags (`FLAGS.md`) |
| `TScript.value(text)`, `raw_value(text)` | Reads an argument as a number |
| `TScript.register(name, handler)`, `register_stub(name)`, `unregister(name)`, `is_stub(name)`, `command_names()`, `stub_names()` | Commands |
| `TScript.register_special(name, handler)`, `register_constant(name, value)`, `register_var(name, getter, setter)` | Specials, constants, variables backed by code |
| `TScriptMovement.register(step, handler)` | A movement step |
| `TScript.maps`, `map_dirs`, `sounds`, `sound_dirs`, `music`, `music_dirs`, `fanfares`, `fanfare_dirs` | Where `MAP_X`, `SE_X`, `MUS_X` and fanfares are found |
| `TScript.clear_cache()` | Forgets compiled files (to reload changed ones) |
| `TPksCompiler.compile(source, options) -> {ok, output, error}` | The compiler by itself |
| `TesseraMapScripts.of(map)` | The scripts node of a map: `run(label, target)`, `is_running()`, `contexts`, signals `script_started`, `script_finished` |

## Trainer battles (Pokémon module)

| Command | What it does |
|---|---|
| `trainerbattle_single ID[, INTRO, DEFEAT]` | Intro text, then the battle against trainer ID (`THIS` for the character talked to, a character's name, or the id of a trainer of the project: `data/trainers/<id>.json`, made in the editor's Trainers module). Won: beaten for good and VAR_RESULT = 1. Already beaten: only its defeat text. |
| `trainerbattle_no_intro ID` | The same without the intro text. |
| `trainerbattle_two_trainers ID` | For now, the first trainer's battle. |
| `setwildbattle SPECIES, LEVEL` then `dowildbattle` | A wild battle against that Pokémon. SPECIES may be the id of a wild Pokémon of the project, `data/wild/<id>.json` (written as a trainer's Pokémon: `species`, `level`, `item`, `ability`, `moves`, `difficulty`, `gigantamax`, `tera_type`, `evs`), and LEVEL is left out. Won or caught: VAR_RESULT = 1 and the character talked to goes away. |
| `raidbattle SPECIES, LEVEL[, gmax]` | The same as a Dynamax raid (or `raidbattle ID` with a wild Pokémon file). |

A trainer file may have `"mechanic"`: `mega`, `zmove`, `dynamax` or `terastallize`; its Pokémon use it
on their first turn (their Mega Stone, Z-Crystal, Gigantamax factor or Tera type), and `dynamax` /
`terastallize` allow that mechanic in its battle without the game flags.

## Shops (Pokémon module)

| Command | What it does |
|---|---|
| `pokemart(Name)` | The clerk's Buy / Sell / No thanks! menu with the items of `mart Name { ITEM_POTION ITEM_POKE_BALL }`. |
| `pokemart(BADGE)` | The same with the Poké Mart's stock for the player's badges (as B2W2). |
| `pokemart(N)` | B2W2's shop number N (its other marts). |
