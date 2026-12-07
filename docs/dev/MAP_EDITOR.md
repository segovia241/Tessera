# Map editor (app)

The project editor (`app/screens/t_editor_screen.gd`) edits a project's maps without loading them
as Godot resources: their `res://` paths are the project's, so `app/map_editor/` reads the files as
text and keeps every line, to write back only what changed. Generic (rpg): no Pokémon code here;
modules add panels through `TAppModule.editor_tabs` / `create_editor_panel`.

| File | Role |
|---|---|
| `t_godot_text.gd` (`TGodotText`) | A `.tscn` / `.tres` split into sections (`ext_resource`, `sub_resource`, `node`, `resource`) with header attributes and raw property values (multi-line values kept whole), every line kept; helpers for `ExtResource("id")`, `Vector2i(...)`, strings, project paths |
| `t_tile_cells.gd` (`TTileCells`) | A `TileMapLayer`'s `tile_map_data`: 2-byte version, then 12 bytes per cell (x, y signed 16-bit; source, atlas x, atlas y, alternative unsigned 16-bit; little endian), base64 in the scene. Reads and writes it byte for byte |
| `t_editor_tileset.gd` (`TEditorTileSet`) | Also `data()`: the data layers' tile set made in code by `TDataTiles` (collision: elevation columns, walkable / blocked rows; a tile per registered behavior, module ones included), as the game and the Godot overlay draw it |
| `t_editor_tileset.gd` (cont.) | A project `TileSet`: tile size, atlas sources with their texture (loaded from the project's image), region size, margins, separation and the cells that hold tiles. Cached per file |
| `t_editor_map.gd` (`TEditorMap`) | A project's maps (`list`: scenes whose root runs `tessera_map.gd`, outside `addons/`) and one map's tile layers in order (cells, tile set, z index, visibility; `Collision` / `Behavior` / group `tessera_data` are data layers) |
| `t_map_view.gd` (`TMapView`) | The canvas: draws the visible tile layers (only cells in view), grid, map outline and the cursor (the pencil's stamp half see-through, the block being picked); the tools (pencil, bucket, eyedropper) on `active_layer`. With water or lava, the layers above it and the events go to a `Pass` drawn after the liquid; with the game's colours on, the grid, outline and cursor go to a last `Pass` over them |
| `t_map_screen_colours.gd` (`TMapScreenColours`) | The game's screen effects over the map at an hour picked in the toolbar, with the map's light (GAME_SHELL.md, "Screen effects"); off by default |
| `t_map_liquid_view.gd` (`TMapLiquidView`) | The map's water and lava as the game draws them, over the layer with their tiles (WATER.md, "In the app's map editor"); the toolbar's water button turns it off |
| `t_tile_stamp.gd` (`TTileStamp`) | What is painted: a block of tiles from the palette (`from_atlas`) or the map (`from_layer`); an empty cell erases; `tile_for` lays it in a pattern (bucket) |
| `t_tile_palette.gd` (`TTilePalette`) | One atlas source at 2x: click a tile, drag a block; `mark` shows a stamp picked on the map |
| `t_map_history.gd` (`TMapHistory`) | Undo / redo: one edit per action (a pencil stroke, a fill) with each cell's tile before and after; dirty state since the last save; the layers a save rewrites |

## Controls (as in porymap)

| Action | Mouse / key |
|---|---|
| Scroll | wheel (Shift: sideways) |
| Zoom at the pointer | Ctrl + wheel |
| Pan | middle button, or Space + left button |
| Zoom in / out / fit | Ctrl + `+` (or `=`) / Ctrl + `-` / Ctrl + `0` |
| Grid | Ctrl + G |
| Pencil / bucket / eyedropper | N / B / E (toolbar over the map) |
| Paint | left button (drag: a stroke; a block stamp follows its grid from where the stroke started) |
| Fill | bucket + left button (Ctrl: every matching tile of the map) |
| Pick from the map | right button (drag: a block; an empty cell erases), or the eyedropper |
| Undo / redo | Ctrl + Z / Ctrl + Y or Ctrl + Shift + Z |
| Save | Ctrl + S (only the changed layers' `tile_map_data` lines are rewritten) |

Animated tiles: the view plays Godot's tile animations (`TEditorTileSet.Source.animations`,
`region_at`; read from `x:y/animation_frame_N/duration`, `animation_separation`, `animation_columns`,
`animation_speed`). Tiles tab → Animated tile: pick a sprite sheet with the frames in a row; the
window guesses the frames (square, as tall as the sheet), plays them and lets you change frame
size, count and seconds per frame; Add copies the sheet to `res://assets/tiles/animated/`, adds an
atlas source to the active layer's tile set file (each tile of the first frame plays the row; a
block uses `animation_separation` so frames are a block apart) and selects it to paint. A new sheet
is imported by Godot the next time the project opens.

Step effects (the Effects tab of the Data module since 2026-12-01, as they are the project's, not a
map's; the Collision tab, where the behaviors that play them are painted, has an "Edit step effects"
button that opens it; `t_step_effects_panel.gd`): the project's `data/step_effects.json`, one
card per effect (playing preview, behavior, frames, seconds per frame, In front, Hold); Add effect
copies a sprite sheet into `res://assets/step_effects/` with its frames guessed; every change is
written at once. The game side is the runtime's `TStepEffects` / `TStepEffectSprite`
(`addons/tessera_runtime/field/`): when a character enters a cell whose behavior has an effect, a
sprite plays on the cell, y-sorted just in front of or behind the character (one behind is sorted a
cell higher, drawn on its cell, so a character still stepping down into the cell, a surfer, stays over it), and with Hold keeps
its last frame while the character stays (Emerald's tall grass). Two more fields of the file, not
shown in the Effects tab yet: `linger` (seconds the last frame stays, fading out, footprints) and
`turn` (the sprite is centred on the cell and turned the way the character walks, the sheet drawn
facing down); a third, `directions` (the sheet has a row per way the character walks: down, up,
left, right), was added for the soft grounds' marks (`TILE_BEHAVIORS.md`), which play on their own
besides the file's effects. The world's signal carries the map
by its instance id, since a world can outlive its map (a multiplayer host keeps the world of a map
nobody shows); the pokebw2 trainers and wild encounters hook the world the same way. The Pokémon template ships
Emerald's tall grass (frames in play order) and the ripple, sand footprint, short and long grass
sheets in `assets/emerald/step_effects/`.

Map properties (the Properties tab; `t_map_properties_panel.gd` with `ALL_GROUPS`): a section that
folds per group (place, music and weather, rules, the groups modules add with
`TAppModule.map_property_fields`, connections last; folded ones stay folded while the app runs;
`show_tab_id("properties:<group>")` opens the tab on that section). Pickers do not grow to their
longest choice (`fit_to_longest_item` off), so the panel keeps the side panel's width. Each
field written to the map file as it changes by `TMapPropertiesText` (a value back at its default
removes the line). A map without properties gets them; a module field turns rpg properties into the
module's subclass. Music lists the audio in the project's `music`/`bgm`/`songs` folders.

Warps and connections (`t_map_connections.gd`): double-clicking a warp opens the map it leads to
with its arrival warp selected (asking first when the open map has unsaved changes). The open
map's connections are drawn past its edges, see-through, where the game puts them
(`TMapConnections.origin`, the same math as the runtime's `TMapEdges`); double-clicking one opens
it. The Connections group under the map properties lists them (map, side, offset); adding, changing
or removing one is mirrored on the neighbour (opposite side and offset), as porymap does. The
connection resources are rewritten before the properties resource, sharing one script resource.

Events (`t_map_event.gd`, `t_event_inspector.gd`): the map's player start, characters (with their
`TesseraEvent` child) and warps, read from its root's children by script and kept as raw property
lines; the scripts and the sheet are kept as paths and their ext resource ids are found or added on
save. A save replaces the event nodes where the first one was and leaves every other line as it
was; saving again without changes writes the same file. Event actions are undo steps holding the
events before and after. Select tool (V): click selects, drag moves, Del deletes (never the player's
start), Ctrl + D duplicates to the next free cell, Esc deselects, double-clicking a warp opens where
it leads. "+" adds a character, sign, item ball or warp at the middle of the view. The floating
inspector edits the selected event: name, sprite, facing, movement, blocking, script label, message,
local id and hide flag; for warps the kind, the map and warp it leads to, its size and the facing
on arrival.

Wild Pokémon (the Pokémon module's tab, `app/modules/pokebw2/encounters/`): modules give the
editor map-aware panels with `TAppModule.create_map_editor_panel(tab, project, map)`, shown again
when another map opens. `TMapEncounters` reads which table the open map's properties name
(`encounter_table`, and `season_encounter_tables` for a season of its own) and the tables in the
project's `assets/encounters/<id>.tres`, loaded and saved with Godot's resource loader (their
scripts have the same paths in Tessera). Map property changes are written to the map file at once,
without the unsaved tile changes; plain rpg properties become `TBw2MapProperties` (which extends
them) when a table is added. `TEncountersPanel`: season (whole year or a season, which can copy the
year's table into one of its own), the kind (grass, dark grass, shaking grass, Surf, rippling water,
fishing, fishing in ripples, Emerald's three rods; with how many slots are filled), its rate, and a
row per slot: its chance, the species with its menu icon (`TSpeciesPicker`, a search over the
project's dex with lazily loaded icons) and the levels. Every change is written to the table.
The tab is wide (the map's place) and laid out as a bar (season; Import: another table of the
project copied into this map's own; Preset: the map made to use a project table as it is, shared),
then the method picker (every kind, each with its filled slots) and the kind's rate, the slots as a
table (number; the slot's chance, fixed by the game as B2W2's odds tables, so shown and not
edited; the species as a framed picker button with its icon and an arrow, "Choose a Pokémon" when
empty, the picker's first row emptying it; levels) and a summary card (chance covered, slots
filled, level range, the most common species). Without a table, an empty state offers Add first
encounter, a preset or an import.

Capture zones (the Pokémon module's map tab, `app/modules/pokebw2/zones/t_capture_zones_panel.gd`,
`TCaptureZonesPanel`; what they are for: `docs/dev/pokebw2/CHALLENGE.md`): the zone of the whole map
(`capture_zone`; first item "Its place name" = empty), the zone given to new areas, the map's areas
(`capture_zone_areas`, one row each: its cells, its zone, Remove) and the project's zones
(`data/capture_zones.json`: id and shown name, Add zone, Remove). While the tab is open the areas are
drawn over the map, each zone in its own colour with its id, the selected one stronger
(`TMapView.set_areas`); a left drag over the map draws a new area (`TMapView.area_drawn`, cut to the
map) and a click on one selects it (`area_clicked`). A module panel gets the map view when it has
`attach_map_view(view)`; the editor clears the areas (`TMapView.clear_areas`) whenever another tab
opens. The areas are written as one line of the properties, `capture_zone_areas =
Array[Dictionary]([{"cells": Rect2i(x, y, w, h), "zone": &"ID"}])`, at once, as the other
properties; the zones file at once too. Pending, for after the trailer (the owner's order, 2026-12-06): moving
or resizing an area by dragging its edges (now: remove it and draw it again), undo, and room for
long zone ids (the project's zone list cuts them).

Data layers (`Collision`, `Behavior`) have their own tab, Collision (porymap's), next to Tiles:
there they show over the map, see-through (`TMapView.data_alpha`, the tab's Opacity slider, from
`DATA_ALPHA`), and the palette under the map shows their pages (Collision, Behaviour); back on Tiles
they hide again. Each tab paints the layer last chosen in it (`_tile_layer_name`,
`_data_layer_name`), and a painting tool chosen after the events goes back to the tab it came from.
The Tiles tab lists only the tile layers. A map without a `Behavior` layer gets one (empty, not in
the file); `TEditorMap.save` writes its node after the last tile layer the first time it holds
cells, with the map's data tile set, and reads the text again. A test loads such a saved scene in
Godot and checks the painted cells.

Side panel: the Tiles tab, then the other tabs. The Tiles tab lists the tile layers, the one drawn
last on top (the checkbox shows or hides a layer, the name makes it the one painted; "↑" marks a
layer over the characters), then the data layers apart, then the grid. A map has as many tile layers
as wanted: "+" adds one (its name, a tile set of the project, `TEditorMap.tile_sets`, and whether it
is drawn over the characters) just over the painted layer; each layer's arrows move it in the
drawing order and its menu renames it, changes its tile set (its cells stay) or its place over or
under the characters, or deletes it (asking first). The game needs nothing else: `TesseraMap` reads
every `TileMapLayer` (`z_index` over 0: over the characters). These changes edit the scene's text
at once (`TEditorMap.add_layer`, `remove_layer`, `rename_layer`, `move_layer`,
`set_layer_tile_set`, `set_layer_above`: the node block is added, removed, moved or its line
changed, the tile set's `ext_resource` found or added); the screen saves pending edits first and
opens the map again (`change_layers`), so they are not undo steps. Every layer has the map's size:
`bounds` and Change size cover all of them. The tile palette is under the map (a split you can drag), shown
with the Tiles tab: the active layer's tile set, whole, with a sheet picker when it has several and
"Animated tile"; it keeps where each tile set and sheet was scrolled when the layer changes. Leaving the editor with
unsaved changes asks first. The status line shows the map, its size in cells, the zoom and the hovered cell.

## Blocks

1. View and open maps. 2. Paint tiles (done). 3. Collision and behaviour layers (done). 3. Collision and behaviour layers. 4. Wild encounters
(Pokémon module). 5. Events. 6. Map properties. 7. Warps and connections. 8. New map and resize.
9. Pokémon events. 10. Hidden extras.

## Trainers module

Modules can add entries to the rail (`TAppModule.editor_areas`: id, title, icon), each a page with
the module's tabs whose `area` is that id (tabs across the top when there are several). The Pokémon
module adds Trainers (`app/modules/pokebw2/trainers/`): `TTrainerFiles` reads and writes the
project's `data/trainers/<id>.json` (the files `TBw2Trainers` battles with), and `TTrainersPanel`
lists them (search, New with a name, the id made from it; Duplicate; Delete, asking first) and shows
the chosen one: its class's sprite (the first frame of the imported front sprite), name, class (the
class's base money comes with it), single or double, base money, its dialogs and its team of up to six Pokémon as cards: species (picker with icons), level, held item
(the event panel's item picker), ability (Auto or one of the species', hidden included), gender,
difficulty (with the IVs it gives) and four moves (by name from the battle dex, written by id; an
empty one means the moves of its level). Every change is written at once.

The Trainers module has two tabs, Trainers and Classes. The trainer's class is a button with the
class's sprite that opens a searchable list of the classes with their sprites (`TSpeciesPicker`
with `allow_empty` off and its own placeholder); choosing one also gives the trainer the class's
base money. The Classes tab (`TTrainerClassesPanel`, `TTrainerClassFiles`) lists every class with
its sprite, searched by name or id, and edits the chosen one: name, sex, base money, the music when
one spots the player, of the battle and of the victory, and its front sprite (one of the sprites
there are, or Import PNG: one frame standing on its bottom middle, written to the project's
`assets/trainers/front/<id>/` as `frames.png` and `anim.json`). Tessera's 236 classes (B2W2's,
`addons/tessera_pokebw2/battle/trainers/classes.json`, 7 with an imported sprite) are only read: the
project keeps what it changes and its own classes (New class, Delete) in `data/trainer_classes.json`,
which the game lays over Tessera's (`TBw2TrainerClasses.data`, `ids`), and the game looks for a
class's sprite in the project first (`front_sprite`). Restore original takes a Tessera class's
changes away. Test: `tests/app/test_trainer_classes.gd`.

The third tab, Music (`TBattleMusicPanel`, `TBattleMusicFiles`), holds the tracks the classes may
choose, one card per kind: when a trainer spots the player, the battle, the victory. Each track can
be listened to in the editor and shows how many classes use it; Add offers Tessera's tracks
(`addons/tessera_pokebw2/field/music`, by name: "vs_trainer") and the project's music (the maps'
folders), Import file copies an OGG, MP3 or WAV into the project's `assets/audio/battle_music/`
(not a folder the maps' music picker reads). The lists are kept in `data/battle_music.json`; a
project without it offers Tessera's tracks of each kind (`eye_*`, `vs_*`, `win*`). The Classes tab's
three music pickers offer only these; a class whose track is not offered keeps it, shown marked and
not choosable. A class's track is a Tessera name or a project path (`res://...`), which the game
loads as it is (`TBw2TrainerClasses._music`). The wild battle's music is not here: it is fixed
(`TBw2WildBattle.default_music`). Tessera ships 6 tracks; B2W2's classes name others too (`eye_04`,
`vs_gymleader`, `win3`...), which play nothing until a project offers a track of its own.

Dialogs are multi-language, one language at a time: a Language picker (the columns of the
project's `i18n/game.csv`, by name; the choice kept while the app runs), then for each event of
`TTrainerFiles.MESSAGE_EVENTS` (before the battle, first damage, last Pokémon sent, last Pokémon
under half its HP, on losing: B2W2's TRMSG_START, FIGHT_FIRST_DAMAGE, FIGHT_POKE_LAST,
FIGHT_POKE_LAST_HP_HALF and LOSE) its text in that language (game texts: `app/services/t_game_texts.gd`, `TGameTexts`, which
reads and writes that file keeping its other rows). The trainer keeps each line's key in `messages`
(`TRAINER_<ID>_<EVENT>`, made the first time the line is written; an older file's `intro` or
`defeat` moves into it); duplicating copies the lines under the copy's keys, deleting removes them.
The game shows the translated BEFORE_BATTLE and ON_DEFEAT lines as the intro and defeat texts; the
three lines said during the battle are kept for the battle to show.

## Layout (as porymap)

The Maps module is laid out in cards (`_card`, the theme's `CardFlush`): the map list on the left
(its title with the maps' folder, New map and New group), the toolbar (on its right the map's tile
size, the grid, the player view, the water and lava as in the game and the game's colours as toggles, the last with an hour picker), the map, the Tileset card under it (its title, the
layer it is for, the sheet, the palette's zoom, `TTilePalette.zoom` stepping through `ZOOMS`, and
"Animated tile"; a footer with the sheet's image, its tiles, the tile size, the zoom and the
pencil's tile with its picture) and the side panel. The Layers card (the Tiles tab) has Add,
Duplicate (`TEditorMap.duplicate_layer`: the node copied, cells and all, just over it) and the
painted layer's menu, and "Layer options": opacity (the node's `modulate` alpha,
`set_layer_opacity`, drawn see-through in the view; written when the slider is let go), Lock layer
(`TMapView.locked_layers`: the editor does not paint it; not saved) and the grid. The status line
runs across the bottom: the map (" •" when changed), its size and the zoom, its tile layers,
Modified / Saved, the cell under the pointer and the painted layer's tile there. Map tree items
carry an icon by kind (`TMapTree.KIND_ICONS`) and the By kind sections an icon and capitals.
The Events tab's card has its title and "+" (Add event) as an icon. Leaving the Collision tab for
any other hides the data layers; a painting tool chosen after the events goes back to the painting
tab last shown (`_paint_tab`). The connections have a tab of their own (Connections, after
Properties). A module tab with `"wide": true` (Wild Pokémon) takes the map's place in a centred
column (`WIDE_MAX_WIDTH`): the map, the tiles and the side panel hide, the map list stays. Pickers
in the event inspector do not grow to their longest choice. The species graphics editor opens from
the Data module (Species graphics), not from the map's tabs.
Not taken from the reference design: layer blending, a snap toggle and a settings module (nothing
in Tessera does them yet).

A rail on the far left holds the editor's modules: Maps (everything below) and Data, the module
tabs about the whole project rather than one map (`"area": &"data"` in `TAppModule.editor_tabs`:
the Pokémon module's marts), shown only when there is one. `show_tab_id` opens a tab of either.

Tabs across the top, each its own page in the right panel: Tiles (the tile layers), Collision (the
data layers), Events
(add, the map's events with their sprites, the selected one's properties), Properties (every map
property group and the connections, in sections), Effects,
then the modules' map tabs (Wild Pokémon). The map list sits on the left (`t_map_tree.gd`, `TMapTree`), a tree with four views and a filter
(a map whose name or path holds its text, with what it hangs under):
By kind (each map's properties `kind`: towns and cities, routes, caves, underwater, indoors, other;
an indoor map hangs under the map its warps lead out to, an upstairs under the floor that does, named
without the outside map's part, "Mart" under Oldale Town, floors as "1F"); Groups (made by hand as
porymap's map groups, kept in the project's `data/map_groups.json`; drag a map onto a group (its
heading or any of its maps; No group takes it out), or use the Group picker under the tree, which
shows the open map's group (No group, each group, New group…); right click a map to move it to a
group, start one with it or take it out, a group to rename or delete it; the header's "…" makes a
new group); Folders (the project's folders); Regions (the project's regions, `data/regions.json`, with
their maps and the maps in none; right click a map to move it to a region or out of it; in the
Groups view a group's menu puts all its maps in a region, docs/dev/REGIONS.md). The view chosen is kept while the app runs; the open map is
selected. The toolbar's
first button or Ctrl + B hides it (hidden on phones). The toolbar is fixed above the map; its tools (pencil, bucket, eyedropper, select) show on the Tiles
and Collision tabs only (`TOOL_TABS`), the other tabs keep the rest of the bar. Picking a tile (the
palette, the eyedropper) keeps the painting tool in use, pencil or bucket (`paint_tool`); only the
select tool and the eyedropper go back to it. The map list's New map and New group are the buttons
of its header (no second ones under the list) and the grid switch is the toolbar's (no second one in
the layer options).

The palette's "+" (`_palette_add`) adds to the active layer's tile set a sheet of tiles from a PNG
(`TEditorTileSet.add_atlas`: copied into `res://assets/tiles/atlases/`, a new atlas source of the
tile set's tile size with a tile for each cell that has something drawn, shown in the palette to
paint at once; Godot imports the picture for the game the next time the project opens) or an
animated tile. The select
tool goes with the Events tab and the painting tools with the Tiles tab: choosing one shows the other.
The sprite picker shows each sheet's first frame, like the event list.

## Map border

What the camera shows past a map's edge where no neighbour map is drawn is the map's border, as
pokeemerald's border block (2 by 2 metatiles): the map's `Border` node, a `Sprite2D` repeating a
small picture (`texture_repeat`) over a region `margin` tiles wider than the map on each side,
behind the map (`z_index` -1; `TesseraMap` clears it under a neighbour). The picture is kept in the
map file, an `Image` sub resource with its RGBA8 bytes, so it needs no import.

The map view draws the border as the game does (`TMapView.set_border`, `_draw_border`): repeated
`margin` tiles past the edge, behind the map, not under a neighbour map.

The Tiles tab has a Map border card (`TMapBorder`, `app/map_editor/t_map_border.gd`;
`TEditorScreen._border_card`): the block drawn three times bigger, each cell taking the pencil's
tile (the palette's choice) when pressed; Use the selection as border (the palette's block, any
size, becomes the whole picture); Reach (the margin in tiles, 12 in the template's maps); Remove
border. A map with none gets a 2 by 2 block of the tile from its first cell. Everything is written
to the map file at once (the old picture's sub resources go) and saving the map still sizes the
region to it. Tried in the test game (2026-12-01): Route 101 with a water border showed water past
its west edge. Test: `tests/app/test_map_border.gd`.

## New map and size

"New map" (under the map list) copies the open map's file to a new one in its folder and empties it
(`TEditorMap.create`): its layers, tile sets, border and root settings stay; the first tile layer
gets the asked size of the fill tile (the pencil's tile, or the tile set's first), the rest empty;
only the player's start, in the middle; no map scripts node; properties down to their script, no
connections. "Change size" (the toolbar's grid button, next to the tools) resizes from the top-left corner as porymap
(`TEditorMap.resize`): cells past the size are cleared on every layer, new ones of the first tile
layer get the tile of its top-left cell (`TEditorScreen.corner_tile`, the pencil's tile only when
that cell is empty); one undo step (history groups). Saving sizes the `Border` sprite to the map.

## Deleting a map

The maps list's trash button deletes the open map; a map's right-click menu has Delete map in every
view (`TMapTree.delete_requested`). `TEditorScreen.ask_delete_map` asks first (the open map's unsaved
changes are saved or dropped before), and `TMapDelete` does it so the project does not break:

- Every text file of the project (`.tscn`, `.tres`, `.pks`, `.json`, `.gd`, `.cfg`, `.godot`; not
  `.godot/`, `.git/`, the trash nor the loop tool's work folder) is searched for the map's path, its
  uid and the name scripts give it (`MAP_ROUTE_101`).
- Cleaned on deleting: other maps' connections to it (`TMapConnections.write`), the network rooms'
  `shared_maps` lists, its map group and its region.
- In the way: anything else, as a warp's `target_map`, `dive_map` / `emerge_map`, a script's
  `warp(MAP_X)` or `setrespawn(MAP_X)`, the intro's `start_map` or `fallback_map` (in the project's copy of the addon or its
  `screens/bw2_intro/`).
  Then nothing is deleted and the dialog lists each place (what it is, file and line, its text), with
  a button to open a map that holds one.
- The map's files go to the project's trash, `.tessera_trash/<date-time>/` (with `.gdignore`, so the
  game never imports it): the scene, its script file and its wild encounter tables, each only when no
  other file or map names it. The project's only map is never deleted.

On the template's maps: Route 101, Route 102, Petalburg City and Granite Cave can be deleted; the
others are needed by warps, scripts or the intro. Tried on a copy of the test game: Route 101 deleted
(2 connections, 10 shared lists and its region cleaned), then all 15 maps left opened in the game with
no error. Test: `tests/app/test_map_delete.gd`.

## Pokémon events

Modules give events a component child (`TAppModule.event_components`, child name to script), add
entries to "Add event" (`new_events`) and show the component's fields in the Events tab
(`create_event_panel`); `TMapEvent` reads and writes the component like the `Event` child. The
Pokémon module's component is `Pokemon` (`TBw2FieldEvent`, addons/tessera_pokebw2/field): item
ball, hidden item, berry tree, static Pokémon, trainer, or an obstacle a field move clears (tree for
Cut, rock for Rock Smash, boulder for Strength: no fields; `FIELD_MOVES.md`). A waterfall is painted as
the behavior `waterfall` on the Collision tab. Its panel (`TBw2EventPanel`) picks items
and species from searchable lists with icons; a trainer's team is up to six "Species level". A
trainer's first field picks one of the project's trainers (the Trainers module) or "Its own". Only a
trainer that is ready can be picked (`TTrainerFiles.problems`: at least one Pokémon with a species,
and the Before the battle and On defeat lines written in the game's main language, the first, which
the others fall back to); the others are listed disabled, "(incomplete)", their tooltip saying what
they lack, a character already on one shows a warning, and the trainer's sheet in the Trainers
module says the same at its top. Made from the character's own fields ("Make a project trainer") it is
chosen whatever it lacks. With a
project trainer (`trainer_id`) the character's own name, class, money, double, texts and team hide,
its sight stays, and a summary (name, class, the team's icons) and "Edit in Trainers" (opens the
module on it) show; "Make it a project trainer" writes the character's own fields as a new trainer
of the project and picks it. `TTrainerFiles.read` gives numbers as ints (JSON reads them as floats).
Item balls, hidden items and static Pokémon get a hide flag (`FLAG_<MAP>_<NAME>`) when added.

In the game `TBw2FieldEvent` builds its script (`TBw2FieldEvents.source`, registered with
`TScript.register_program`) and points its `Event` at it: `finditem` for items, `berrytree(item,
quantity, key)` (once a day, the day kept in the save) for berry trees, and `setwildbattle` /
`dowildbattle` (now real: the wild battle with its transition; won or caught, the character goes
away through its flag) for static Pokémon. Trainer battles are not in the game yet: a trainer says
its text before battle.

## Hidden extras

The toolbar's last button ("More tools") keeps the rarely used tools out of the way, as porymap:
player view (P: the rectangle the game's camera shows around the pointer, from the project's
viewport size, the map's `camera_zoom` and the tile size), ruler (R: left drag measures in cells
instead of painting), grid (Ctrl + G) and history (Ctrl + H: every undo step since the map opened,
named by what it did; clicking one goes back or forward to right after it, `TMapHistory.go_to`).

Module tabs, map property groups and events only show for projects that use the module
(`TAppModule.applies_to`; the Pokémon module: the project has its addon or dex data).
