class_name TMapEncounters
extends RefCounted
## The wild encounter tables of a map open in the map editor: which table its Pokémon properties
## name (`encounter_table`, and `season_encounter_tables` for a season of its own), and the tables
## themselves in the project's `assets/encounters/<id>.tres` (`TBw2EncounterTable`). Changes to the
## map's properties are written to the map file at once, without its unsaved tile changes; tables
## are written as they change.

const TABLE_DIR: String = "res://assets/encounters"
const BW2_PROPERTIES: String = "res://addons/tessera_pokebw2/maps/t_bw2_map_properties.gd"
const PLAIN_PROPERTIES: String = "t_map_properties.gd"
const ALL_YEAR: int = -1
const SEASON_NAMES: PackedStringArray = ["spring", "summer", "autumn", "winter"]

var project_dir: String = ""
var map: TEditorMap = null


func _init(p_project_dir: String, p_map: TEditorMap) -> void:
	project_dir = p_project_dir
	map = p_map


## The map's properties resource, or null when it has none.
func properties() -> TGodotText.Section:
	if map == null or map.text == null:
		return null
	var nodes: Array[TGodotText.Section] = map.text.of_kind("node")
	if nodes.is_empty():
		return null
	return map.text.sub_resource(TGodotText.reference_id(nodes[0].property("properties")))


func has_properties() -> bool:
	return properties() != null


## The table id of the whole year (`ALL_YEAR`) or of a season (0 spring .. 3 winter; "" when the
## season uses the whole year's).
func table_id(season: int = ALL_YEAR) -> String:
	var section: TGodotText.Section = properties()
	if section == null:
		return ""
	if season == ALL_YEAR:
		return name_value(section.property("encounter_table"))
	var seasons: PackedStringArray = season_ids(section)
	return seasons[season] if season < seasons.size() else ""


## The table a season really uses: its own, or the whole year's.
func used_table_id(season: int) -> String:
	var own: String = table_id(season) if season != ALL_YEAR else ""
	return own if not own.is_empty() else table_id(ALL_YEAR)


## Names `id` as the table of the whole year or of a season, and writes the map file.
func set_table_id(season: int, id: String) -> Error:
	var section: TGodotText.Section = properties()
	if section == null:
		return ERR_DOES_NOT_EXIST
	_make_pokemon_properties(section)
	if season == ALL_YEAR:
		map.text.set_property(section, "encounter_table", "&\"%s\"" % id)
	else:
		var seasons: PackedStringArray = season_ids(section)
		seasons.resize(SEASON_NAMES.size())
		seasons[season] = id
		var parts: PackedStringArray = PackedStringArray()
		for value: String in seasons:
			parts.append("&\"%s\"" % value)
		map.text.set_property(section, "season_encounter_tables", "Array[StringName]([%s])" % ", ".join(parts))
	return map.text.save()


## The id a new table of this map takes: the map's file name, with the season after it.
func new_table_id(season: int = ALL_YEAR) -> String:
	var base: String = map.res_path.get_file().get_basename()
	return base if season == ALL_YEAR else "%s_%s" % [base, SEASON_NAMES[season]]


func table_file(id: String) -> String:
	return TGodotText.project_file(project_dir, TABLE_DIR.path_join(id + ".tres"))


## The table `id` read from the project (null when it has no such file).
func load_table(id: String) -> TBw2EncounterTable:
	if id.is_empty() or not FileAccess.file_exists(table_file(id)):
		return null
	return ResourceLoader.load(table_file(id), "", ResourceLoader.CACHE_MODE_IGNORE) as TBw2EncounterTable


## Writes a table to the project.
func save_table(id: String, table: TBw2EncounterTable) -> Error:
	DirAccess.make_dir_recursive_absolute(table_file(id).get_base_dir())
	return ResourceSaver.save(table, table_file(id))


## Gives the whole year or a season a table of its own: a copy of `from` (or an empty table), saved
## and named by the map. Returns it.
func create_table(season: int, from: TBw2EncounterTable = null) -> TBw2EncounterTable:
	var id: String = new_table_id(season)
	var table: TBw2EncounterTable = from.duplicate(true) as TBw2EncounterTable if from != null else TBw2EncounterTable.new()
	table.source = ""
	save_table(id, table)
	set_table_id(season, id)
	return table


## A `&"name"` / `"name"` value as text.
static func name_value(value: String) -> String:
	return TGodotText.string_value(value.strip_edges().trim_prefix("&"))


static func season_ids(section: TGodotText.Section) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var value: String = section.property("season_encounter_tables")
	var open_at: int = value.find("([")
	if open_at < 0:
		return out
	var inside: String = value.substr(open_at + 2).get_slice("]", 0)
	for part: String in inside.split(",", false):
		out.append(name_value(part))
	return out


## Turns plain rpg map properties into the Pokémon ones, which extend them.
func _make_pokemon_properties(section: TGodotText.Section) -> void:
	var script: TGodotText.Section = map.text.ext_resource(TGodotText.reference_id(section.property("script")))
	if script == null or not script.attribute("path").ends_with(PLAIN_PROPERTIES):
		return
	map.text.lines[script.start] = "[ext_resource type=\"Script\" path=\"%s\" id=\"%s\"]" % [BW2_PROPERTIES, script.attribute("id")]
	script.attributes["path"] = BW2_PROPERTIES
	script.attributes.erase("uid")
