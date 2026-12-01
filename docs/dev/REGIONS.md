# Regions

A project's regions and the maps in each, for what depends on where the player is (in the Pokémon
module, regional evolutions). Generic: the file, the editor's module, the map list's view and the
map properties' field are `rpg`; a module adds fields to a region.

## The file

`res://data/regions.json`, read and written by `TRegions` (`addons/tessera_runtime/maps/t_regions.gd`):

```json
{"regions": [
  {"id": "hoenn", "name": "Hoenn", "maps": ["res://maps/route_101.tscn"]},
  {"id": "alola", "name": "Alola", "maps": ["res://maps/oldale_town.tscn"], "evolution_forms": "Alola"}
]}
```

- `id` is made from the name when the region is made (`TRegions.add`, unique) and stays when it is
  renamed; `name` is what the editor shows.
- A map is in one region at most (`TRegions.set_map` takes it out of the others). A map in none has
  no region.
- The other keys are modules' fields (`TAppModule.region_fields`): the Pokémon module's
  `evolution_forms` ("" or missing for none, "Alola", "Galar", "Hisui", "Paldea").
- Maps are kept by their `res://` path, as `data/map_groups.json` does.

In the game `TRegions.load_file` reads it once; `current()` is the region of the scene the player is
on (`of_map(scene_file_path)`), {} when it is in none. Tests use `use(data)` and `current_override`.
A game exported needs the file in its export (`*.json` in the export preset's include filter, as the
project's `data/species/*.json`).

Why a file and not a field of each map's properties: putting many maps in a region at once would
rewrite every map, and a map open in the editor with unsaved changes would put its old properties
back when saved.

## The editor

- **Regions module** (the rail, after Data; `TRegionsPanel`, `app/map_editor/t_regions_panel.gd`):
  the regions on the left (New region), and the chosen one: its name, the modules' fields (with their
  hint), Delete region, and its maps: every map of the project with a check, a filter, Check shown /
  Uncheck shown (everything the filter keeps), and Add a map group (a group's maps at once). A map of
  another region shows that region's name beside it; checking it moves it here. Every change is
  written at once.
- **Map list** (`TMapTree`): the Regions view (a heading per region, the maps in none last); right
  click a map to move it to a region or out of it. In the Groups view a group's menu has "Put the
  group in X" for each region.
- **Map properties**: Region in the Place group (`type` `region` in `TMapPropertiesPanel`), read and
  written in the file, not the map.

Tests: `tests/app/test_regions_panel.gd` (the module, the filter and Check shown, Add group, one
region a map, renaming, the properties field, the map list's view and menu action).
