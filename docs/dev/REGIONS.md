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
  hint), Delete region, and its maps.
  - Regions a module needs (`TAppModule.default_regions`: the Pokémon module's Alola, Galar, Hisui
    and Paldea, each evolving its own regional forms) are added to every project when the editor
    opens it or the module (`ensure_defaults`) and marked `"fixed": true`: a lock in the list, their
    name and fields cannot change and they cannot be deleted; only their maps. A project's own
    regions (New region) can be renamed, given any Regional evolutions and deleted.
  - The maps are a tree with a check on each, grouped as the map list groups them (By kind, each
    indoor map under the map it leads out to; Groups; Folders), with a filter and Check shown /
    Uncheck shown. Checking a heading, or a town with maps under it, checks all of them; a heading
    partly checked shows a dimmed check.
  - A map is in one region and is never moved from one to another: a map of another region shows
    that region's name with a lock and cannot be checked; Check shown and a heading leave it where
    it is. Take it out of its region first.
- **Map list** (`TMapTree`): the Regions view (a heading per region, the maps in none last); right
  click a map in no region to put it in one, a map in a region to take it out. In the Groups view a
  group's menu puts the group's maps that are in no region in a region.
- **Map properties**: Region in the Place group (`type` `region` in `TMapPropertiesPanel`), read and
  written in the file, not the map; a map in a region offers only that region and none.

Tests: `tests/app/test_regions_panel.gd` (the module, the filter and Check shown, Add group, one
region a map, renaming, the properties field, the map list's view and menu action).
