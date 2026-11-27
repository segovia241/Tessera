# Map editor (app)

The project editor (`app/screens/t_editor_screen.gd`) edits a project's maps without loading them
as Godot resources: their `res://` paths are the project's, so `app/map_editor/` reads the files as
text and keeps every line, to write back only what changed. Generic (rpg): no Pokémon code here;
modules add panels through `TAppModule.editor_tabs` / `create_editor_panel`.

| File | Role |
|---|---|
| `t_godot_text.gd` (`TGodotText`) | A `.tscn` / `.tres` split into sections (`ext_resource`, `sub_resource`, `node`, `resource`) with header attributes and raw property values (multi-line values kept whole), every line kept; helpers for `ExtResource("id")`, `Vector2i(...)`, strings, project paths |
| `t_tile_cells.gd` (`TTileCells`) | A `TileMapLayer`'s `tile_map_data`: 2-byte version, then 12 bytes per cell (x, y signed 16-bit; source, atlas x, atlas y, alternative unsigned 16-bit; little endian), base64 in the scene. Reads and writes it byte for byte |
| `t_editor_tileset.gd` (`TEditorTileSet`) | A project `TileSet`: tile size, atlas sources with their texture (loaded from the project's image), region size, margins, separation and the cells that hold tiles. Cached per file |
| `t_editor_map.gd` (`TEditorMap`) | A project's maps (`list`: scenes whose root runs `tessera_map.gd`, outside `addons/`) and one map's tile layers in order (cells, tile set, z index, visibility; `Collision` / `Behavior` / group `tessera_data` are data layers) |
| `t_map_view.gd` (`TMapView`) | The canvas: draws the visible tile layers (only cells in view), grid, map outline and hovered cell |

## Controls (as in porymap)

| Action | Mouse / key |
|---|---|
| Scroll | wheel (Shift: sideways) |
| Zoom at the pointer | Ctrl + wheel |
| Pan | middle button, or Space + left button |
| Zoom in / out / fit | Ctrl + `+` (or `=`) / Ctrl + `-` / Ctrl + `0` |
| Grid | Ctrl + G |

Side panel: Maps (open a map), Layers (show or hide each tile layer, the grid), Tiles (block 2),
then module tabs. The status line shows the map, its size in cells, the zoom and the hovered cell.

## Blocks

1. View and open maps (this). 2. Paint tiles. 3. Collision and behaviour layers. 4. Wild encounters
(Pokémon module). 5. Events. 6. Map properties. 7. Warps and connections. 8. New map and resize.
9. Pokémon events. 10. Hidden extras.
