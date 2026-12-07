# Kuronia: Claude's task list

Started 2026-12-06. The owner dictates tasks here one by one; Claude only writes them down and does
not start any until the owner says so. The trailer plan is `TRAILER.md`.

Each entry: number, date, the task as the owner gave it (their words in quotes when useful), and a
status (`pending`, `doing`, `done`).

## Tasks

2026-12-06: all handed to three agents on branches `fix-menus` (1-4, 6, 7, 13), `fix-box`
(10-12) and `fix-world` (5, 8, 9, 14, 15), worktrees in `Tessera-wt/`; to be merged into a new
branch afterwards.

2026-12-06 (later): the three branches merged into `kuronia-fixes` (made from
`trailer-2026-12-06`), the tests of the systems touched and the warnings check clean; the four
trailer maps and their assets shipped in `template/`, a fresh Kuronia project starts in Pueblo Farol.

1. 2026-12-06, `done`. Title menu sound (Continue, New Game, Options): a sound when a button
   is pressed, and a looping OGG playing in the background. First check whether pokebw2's own
   title menu sounds and music are available. Owner: "necesitamos sonido en el title menu, al
   presionar, un ogg de fondo que tenga loop, revisa si el de pokebw2 está disponible".
2. 2026-12-06, `done`. Sound on the attention screen as well: the title menu's overwrite warning
   ("¡Atención!" before a New Game over a save). Owner: "también sonido en la pantalla de
   atención".
3. 2026-12-06, `done`. New Game / challenge screen:
   - It must work by touch as well.
   - It needs sound.
   - On New Game, first choose one of three modes: Normal, Nuzlocke, Randomlocke. Only after that,
     show the options that belong to the mode chosen.
   Owner: "necesitamos que la interfaz de nueva partida / desafío pueda ser táctil, y también
   necesitamos sonido, al entrar en nueva partida primero debe pedirnos seleccionar entre las 3
   opciones: normal, nuzlocke, randomlocke, luego una vez ahí que nos ponga las opciones acorde a la
   seleccionada".
4. 2026-12-06, `done`. Pressing Start asks for confirmation before going on. Said right after
   task 3, so most likely the New Game / challenge screen's Start (confirm with the owner).
   Owner: "al presionar start debe salirnos confirmación".
5. 2026-12-06, `done`. Change where a new game starts: today it is the truck; it should be one of
   the maps made with the new Kuronia styles; the owner chose Pueblo Farol (`trailer_town`). Owner: "cambiar
   el inicio, actualmente nos deja en el camión, vamos a cambiarlo por uno de los mapas hechos con
   los nuevos estilos".
6. 2026-12-06, `done`. Pause menu: Pokédex, DexNav, Map, PC boxes, Link (conexión) and Pokémon
   each show only once a flag of its own is on (Pokédex flag on → the Pokédex entry shows, and so
   on). Owner: "la pokedex, dexnav, mapa, cajas pc, conexión, pokémon, solo deben ser visibles
   acorde a unas flags que si se activan recién será visible, por ejemplo flag de pokedex si está
   activa mostrar la pokedex en el pause menu etc".
7. 2026-12-06, `done`. Pause menu: clicking or tapping an entry makes no sound; only the
   keyboard does. Owner: "en el pause menu al hacer click en una de las opciones no hace sonido,
   solamente si lo hacemos con teclado".
8. 2026-12-06, `done`. Debug menu: the new Kuronia maps are missing from "Ir a un mapa". Owner:
   "los nuevos mapas creados no aparecen en «ir a un mapa» en el debug".
9. 2026-12-06, `done`. Check that going from one map to another fades the music out and the next
   map's music in, and the same for the Pokémon Center and Poké Mart music. Owner: "verificar que al
   pasar de un mapa a otro se haga fade in y fade out a la música de ese mapa, igual con la música
   de centro pokémon y pokémart".
10. 2026-12-06, `done`. PC storage screen:
    - The hint "Y: change mode" shows twice; "X: box list" should go at the bottom.
    - It must work by touch, and the touch pad must be hidden there (check).
    Owner: "en la UI de pc storage aparecen 2 veces que presionando «Y» se cambia de modo, «X lista
    de cajas» debería ir abajo, la pc storage debe ser táctil y verificar que esté oculto el joypad
    ahí".
11. 2026-12-06, `done`. Releasing a Pokémon: look at Emerald's release animation and use it.
    Owner chose no cry on release (as Emerald). Owner: "al liberar a un pokémon hay una animación, revísala de emerald, aplicarla".
12. 2026-12-06, `done`. Capture zones screen: must work by touch (go back and scroll). Owner:
    "la interfaz «zonas de captura» debe ser táctil: poder regresar y scrollear".
13. 2026-12-06, `done`. Sound on the screens added last, with the sounds the Options screen
    already uses. The Bag screen has none yet either. Owner: "las UIs deben tener sonido, las
    últimas que se agregaron, la UI de opciones tiene sonidos, usar de ahí de la UI de opciones";
    "en la UI de la mochila falta colocar sonido".
14. 2026-12-06, `done`. When a Pokémon faints it should play its cry with a fainting effect. Check
    whether pokebw2 or Emerald does this, and how. Owner: "al debilitarse las especies deben hacer
    su cry pero con un efecto de debilitado, no recuerdo si eso lo hace pokebw2 o esmeralda,
    verificarlo".
15. 2026-12-06, `done`. Surf:
    - The blue ring on the water that shows movement is drawn over the player; it must not be.
    - The shadow is too big while surfing.
    - Check: holding the run button should make surfing faster.
    Owner: "al hacer surf aparece un aro azul encima del personaje dando a entender el movimiento en
    el agua pero eso no debería aparecer encima del personaje, otra cosa es que durante el surf la
    sombra es demasiado grande, verifica: se debería poder surfear más rápido presionando el mismo
    botón que al correr".
16. 2026-12-06, `done`. Title: "Pulsa Start" pulses (darkens and lightens), and the title menu's
    selected entry (Continue, New Game, Options) pulses the same way. Owner: "el pulsa start del
    inicio hay que darle animación > oscurecer y aclarar, igualmente ese mismo efecto a la opción
    seleccionada".
17. 2026-12-06, `done`. New Game modes ("¿Cómo quieres jugar?") and its question pop-up: the mouse
    selects by hover; by touch the first tap selects and the second chooses.
18. 2026-12-06, `done`. New Game and capture zones: the bottom bar of key hints goes; its actions
    become buttons that can be pressed and also show their shortcut key.
19. 2026-12-06, `done`. Locke rules in one tab instead of three: one list with a heading per group
    (owner's choice). Normal mode has no level cap (no rules: straight to the question).
20. 2026-12-06, `done`. An option to turn the DexNav on, in the Options screen (owner's choice).
21. 2026-12-06, `done`. Pause menu: the party mode needs a button to leave it.
22. 2026-12-06, `done`. Shy overworld Pokémon run away too fast and too far to be caught: try
    sneaking (a slower walk that does not scare them), else plain walking; running scares them;
    they flee a shorter distance. Owner: "probemos sigilo a ver como queda, sino solo acercarse
    andando, si corremos se van y además no deben de recorrer tanta distancia".
23. 2026-12-06, `doing`. Battle NPCs for the trailer, made by a subagent on branch `trailer-npcs`
    (worktree `Tessera-wt/npcs`): one per mechanic used against the player (Dynamax, Gigantamax,
    Terastal, Z-Move, Mega Evolution), Primal Groudon, Primal Kyogre, and an event drawn with
    PixelMath that opens a Dynamax raid; then a list of other NPCs the trailer needs.

## Owner's decisions (2026-12-06)

- Ship the 4 trailer maps and their assets in the Kuronia template (`template/`).
- Music fade on map change waits for the fade, as pokebw2 (about 1 s of black on doors that change music).
- No cry when releasing a Pokémon, as Emerald and B2W2.

## Handoff for the next session (2026-12-06, out of credits)

Each agent saved its work as local commits (no push) on its own branch, worktrees in
`~/Documents/GitHub/Tessera-wt/`:

| Branch | Worktree | Tasks | State |
|---|---|---|---|
| `fix-box` | `Tessera-wt/box` | 10, 11, 12 | done, tests clean (`9be5c3bf`, `21ba68af`) |
| `fix-world` | `Tessera-wt/world` | 5, 8, 9, 14, 15 | done, ends at `9aa8fbe8`; shipping the 4 trailer maps in `template/` not started (see below) |
| `fix-menus` | `Tessera-wt/menus` | 1, 2, 3, 4, 6, 7, 13 | done, tests clean (`bb01a721`, `e5349f7d`, `9d671782`) |

Open questions from fix-menus for the owner: new mode / confirm / card designs were wired before the
owner saw them (captures in agent_menus/shots); pause menu still uses La Base de Sky sounds; flag
names `FLAG_SYS_*_GET` (PC, LINK); confirm cursor starts on Begin; B2W2 title track (45 s) has no
loop point and restarts from 0. `test_debug_screens` already failed before.

Next: read `git log trailer-2026-12-06..<branch>` of each, finish the WIP parts, then merge the
three into a new branch made from `trailer-2026-12-06` (the owner asked for it), run the tests of
the systems touched and the warnings check, `--import` once. Open points from the agents:
games made before keep old copies of the box/zones scenes in `screens/`; the template box screen
has no visible Back for touch; pokebw2 also plays a lower cry (0.92) when a Pokémon in yellow HP
comes in (not done). Captures: `~/.cache/tessera_tests/agent_{box,world,menus}/shots/`.

Shipping the trailer maps (owner said yes): copy from `~/.cache/tessera_tests/trailer_maps/Kuronia`
into `addons/tessera_kuronia/template/` at the same paths: the 4 `maps/trailer_*.tscn`,
`tilesets/kuronia_last.tres`, `assets/tiles/atlases/` (borders, chimney_smoke, fountain_jet),
`assets/encounters/trailer_{meadow,coast,crags}`, the 4 `PLACE_TRAILER_*` rows of `i18n/game.csv`,
19 people sprites (`assets/bw2/characters/`), 23 overworld sprites, 21 icons and 20 animated folders
(13 MB, ask the owner whether to ship them) and their cries. Then import, commit `.import`/`.uid`,
fix the Kuronia README's `bw2_intro` row, and check a fresh project lands in trailer_town.
