extends TAppModule
## The Pokémon module: its project template (the Emerald tiles and characters and the maps made with them,
## on top of the base project), its editor tabs and the screens it puts in a new project.

const TEMPLATE_ID: StringName = &"pokebw2"
const SPECIES_TAB: StringName = &"species_graphics"
## The map's capture zones for the challenge rules, painted over the map (`TCaptureZonesPanel`).
const ZONES_TAB: StringName = &"capture_zones"
## The Marts tab: the game's marts and what each sells as the story goes (`TMartsPanel`).
const MARTS_TAB: StringName = &"marts"
## The Trainers module of the editor's rail and its tab: the project's trainers (`TTrainersPanel`).
const TRAINERS_AREA: StringName = &"trainers"
const TRAINERS_TAB: StringName = &"trainers"
## The Trainers module's Classes tab: the trainer classes (`TTrainerClassesPanel`).
const CLASSES_TAB: StringName = &"trainer_classes"
## The Trainers module's Music tab: the tracks the classes may choose (`TBattleMusicPanel`).
const MUSIC_TAB: StringName = &"battle_music"
## The Creatures module of the editor's rail: the project's species (`TCreaturesPanel`), their
## graphics on the sheet's Graphics page.
const CREATURES_AREA: StringName = &"creatures"
const CREATURES_TAB: StringName = &"creatures"
## The module's game screens, copied into a new project's `res://screens/` (`TScreenEject`).
const SCREENS: Dictionary[String, String] = {
	"party": "res://addons/tessera_pokebw2/screens/party/party_screen.tscn",
	"summary": "res://addons/tessera_pokebw2/screens/summary/summary_screen.tscn",
	"box": "res://addons/tessera_pokebw2/screens/box/box_screen.tscn",
	"options": "res://addons/tessera_pokebw2/screens/options/bw2_options_screen.tscn",
	"name_input": "res://addons/tessera_pokebw2/screens/name_input/bw2_name_input_screen.tscn",
	"gender_select": "res://addons/tessera_pokebw2/screens/gender_select/bw2_gender_select_screen.tscn",
	"title": "res://addons/tessera_pokebw2/screens/title/emerald_title_screen.tscn",
	"title_menu": "res://addons/tessera_pokebw2/screens/title_menu/bw2_title_menu_screen.tscn",
	"save": "res://addons/tessera_pokebw2/screens/save/bw2_save_screen.tscn",
	"start_menu": "res://addons/tessera_pokebw2/screens/start_menu/bw2_start_menu_screen.tscn",
	"bag": "res://addons/tessera_pokebw2/screens/bag/bw2_bag_screen.tscn",
	"place_name": "res://addons/tessera_pokebw2/screens/place_name/bw2_place_name_popup.tscn",
	"season_banner": "res://addons/tessera_pokebw2/season/bw2_season_banner.tscn",
	"field_move_cut_in": "res://addons/tessera_pokebw2/screens/field_move/bw2_field_move_cut_in.tscn",
	"encounter_transition": "res://addons/tessera_pokebw2/screens/encounter/bw2_encounter_transition.tscn",
	"battle": "res://addons/tessera_pokebw2/screens/battle/bw2_battle_screen.tscn",
	"bw2_intro": "res://addons/tessera_pokebw2/intro/bw2_intro_screen.tscn",
}
## Project settings a new project gets (section: {key: value as written in project.godot}): New
## Game opens Professor Juniper's introduction; the module's texts and its move names (`moves.csv`) are
## loaded with the game's.
const SETTINGS: Dictionary = {"tessera": {"game/start": "\"bw2_intro\""}, "internationalization": {"locale/translations":
	"PackedStringArray(\"res://addons/tessera_runtime/i18n/runtime.en.translation\", \"res://addons/tessera_runtime/i18n/runtime.es.translation\", \"res://i18n/game.en.translation\", \"res://i18n/game.es.translation\", \"res://addons/tessera_pokebw2/i18n/pokebw2.en.translation\", \"res://addons/tessera_pokebw2/i18n/pokebw2.es.translation\", \"res://addons/tessera_pokebw2/i18n/moves.en.translation\", \"res://addons/tessera_pokebw2/i18n/moves.es.translation\")"}}
## Art folders copied with them, to `res://screens/art/`.
const ART: PackedStringArray = ["res://addons/tessera_pokebw2/art/bw2", "res://addons/tessera_pokebw2/art/emerald"]


func _init() -> void:
	id = &"pokebw2"
	display_name = "Pokémon B2W2"
	description = "Pokémon fangames: Emerald tiles and characters, maps converted from pokeemerald."


## Projects made with the module have its addon; its own template has its dex data.
func applies_to(project_path: String) -> bool:
	return DirAccess.dir_exists_absolute(project_path.path_join("addons/tessera_pokebw2")) or DirAccess.dir_exists_absolute(project_path.path_join("data/pokedex"))


func editor_tabs() -> Array[Dictionary]:
	return [{"id": SPECIES_TAB, "title": "APP_WILD_TAB", "icon": &"pencil", "wide": true},
		{"id": ZONES_TAB, "title": "APP_ZONES_TAB", "icon": &"pokeball"},
		{"id": MARTS_TAB, "title": "APP_MARTS_TAB", "icon": &"layers", "area": &"data"},
		{"id": CREATURES_TAB, "title": "APP_CREATURES_TAB", "icon": &"pokeball", "area": CREATURES_AREA},
		{"id": TRAINERS_TAB, "title": "APP_TRAINERS_TAB", "icon": &"trainer", "area": TRAINERS_AREA},
		{"id": CLASSES_TAB, "title": "APP_CLASSES_TAB", "icon": &"trainer", "area": TRAINERS_AREA},
		{"id": MUSIC_TAB, "title": "APP_BATTLE_MUSIC_TAB", "icon": &"play", "area": TRAINERS_AREA}]


func editor_areas() -> Array[Dictionary]:
	return [{"id": CREATURES_AREA, "title": "APP_CREATURES_MODULE", "icon": &"pokeball"},
		{"id": TRAINERS_AREA, "title": "APP_TRAINERS_MODULE", "icon": &"trainer"}]


func event_components() -> Dictionary[String, String]:
	return {TBw2EventPanel.COMPONENT: TBw2EventPanel.SCRIPT}


## Trainers, item balls, hidden items, berry trees and static Pokémon for "Add event".
func new_events() -> Array[Dictionary]:
	var component: String = TBw2EventPanel.COMPONENT
	return [
		{"id": &"trainer", "label": "APP_BW2_EVENT_TRAINER", "base": "Trainer", "sheet": "youngster", "solid": true, "turns": true, "flag": false,
			"component": component, "values": {"kind": str(TBw2EventPanel.TRAINER)}},
		{"id": &"item_ball", "label": "APP_BW2_EVENT_ITEM", "base": "ItemBall", "sheet": "item_ball", "solid": true, "turns": false, "flag": true,
			"component": component, "values": {"item": "\"potion\""}},
		{"id": &"hidden_item", "label": "APP_BW2_EVENT_HIDDEN_ITEM", "base": "HiddenItem", "sheet": "", "solid": false, "turns": false, "flag": true,
			"component": component, "values": {"kind": str(TBw2EventPanel.HIDDEN_ITEM), "item": "\"potion\""}},
		{"id": &"berry_tree", "label": "APP_BW2_EVENT_BERRY_TREE", "base": "BerryTree", "sheet": "", "solid": true, "turns": false, "flag": false,
			"component": component, "values": {"kind": str(TBw2EventPanel.BERRY_TREE), "item": "\"oranberry\""}},
		{"id": &"static", "label": "APP_BW2_EVENT_STATIC", "base": "Legendary", "sheet": "", "solid": true, "turns": false, "flag": true,
			"component": component, "values": {"kind": str(TBw2EventPanel.STATIC), "species": "\"Mewtwo\""}},
	]


func create_event_panel(map: TEditorMap, event: TMapEvent, edit: Callable, project_path: String) -> Control:
	if event.component_name != TBw2EventPanel.COMPONENT:
		return null
	return TBw2EventPanel.new(map, event, edit, project_path)


## Which regional forms evolve in a region (`TBw2Evolution.REGION_FORMS_KEY`): none, or the forms the
## Dex marks with a region (`evoRegion`).
func region_fields() -> Array[Dictionary]:
	return [{"key": TBw2Evolution.REGION_FORMS_KEY, "label": "APP_REGION_EVOLUTION_FORMS", "type": &"enum",
		"hint": "APP_REGION_EVOLUTION_FORMS_HINT",
		"options": _region_form_options()}]


## The regions of the regional evolutions (Alola, Galar, Hisui, Paldea), each evolving its own forms:
## in every project, not deletable, their Regional evolutions fixed.
func default_regions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for region_name: String in TBw2Evolution.REGIONAL_FORMS:
		out.append({"id": region_name.to_lower(), "name": region_name, TBw2Evolution.REGION_FORMS_KEY: region_name})
	return out


func _region_form_options() -> Array:
	var options: Array = [["", "APP_REGION_FORMS_NONE"]]
	for region_name: String in TBw2Evolution.REGIONAL_FORMS:
		options.append([region_name, region_name])
	return options


## The Pokémon fields of a map's properties (`TBw2MapProperties`).
func map_property_fields() -> Array[Dictionary]:
	var script: String = TMapEncounters.BW2_PROPERTIES
	var group: String = "APP_MAP_GROUP_POKEMON"
	return [
		{"key": "allow_cycling", "label": "APP_MAP_CYCLING", "type": &"bool", "default": "false", "group": group, "script": script},
		{"key": "allow_escape_rope", "label": "APP_MAP_ESCAPE_ROPE", "type": &"bool", "default": "false", "group": group, "script": script},
		{"key": "allow_fly_from", "label": "APP_MAP_FLY_FROM", "type": &"bool", "default": "false", "group": group, "script": script},
		{"key": "party_followers", "label": "APP_MAP_PARTY_FOLLOWERS", "type": &"bool", "default": "true", "group": group, "script": script},
		{"key": "wild_encounters", "label": "APP_MAP_WILD", "type": &"bool", "default": "true", "group": group, "script": script},
		{"key": "wild_overworld", "label": "APP_MAP_WILD_OVERWORLD", "type": &"enum", "default": "-1", "offset": -1, "group": group, "script": script,
			"options": ["APP_MAP_WILD_OVERWORLD_GAME", "APP_MAP_WILD_OVERWORLD_CLASSIC", "APP_MAP_WILD_OVERWORLD_VISIBLE", "APP_MAP_WILD_OVERWORLD_MIXED"]},
		{"key": "seasonal", "label": "APP_MAP_SEASONAL", "type": &"bool", "default": "true", "group": group, "script": script},
		{"key": "bike_surf_music", "label": "APP_MAP_BIKE_MUSIC", "type": &"bool", "default": "true", "group": group, "script": script},
		{"key": "dynamax_zone", "label": "APP_MAP_DYNAMAX", "type": &"bool", "default": "false", "group": group, "script": script},
		{"key": "battle_environment", "label": "APP_MAP_BATTLE_PLACE", "type": &"enum", "default": "0", "group": group, "script": script,
			"options": ["APP_MAP_BATTLE_AUTO", "APP_MAP_BATTLE_GROUND", "APP_MAP_BATTLE_CAVE", "APP_MAP_BATTLE_INDOOR"]},
		{"key": "battle_background", "label": "APP_MAP_BATTLE_BACKGROUND", "type": &"name", "default": "", "group": group, "script": script},
		{"key": "capture_zone", "label": "APP_MAP_CAPTURE_ZONE", "type": &"name", "default": "", "group": group, "script": script},
		{"key": "dive_map", "label": "APP_MAP_DIVE", "type": &"map", "default": "", "group": group, "script": script},
		{"key": "emerge_map", "label": "APP_MAP_EMERGE", "type": &"map", "default": "", "group": group, "script": script},
		{"key": "respawn_x", "label": "APP_MAP_RESPAWN_X", "type": &"int", "default": "-1", "min": -1, "max": 255, "group": group, "script": script},
		{"key": "respawn_y", "label": "APP_MAP_RESPAWN_Y", "type": &"int", "default": "-1", "min": -1, "max": 255, "group": group, "script": script},
		{"key": "respawn_facing", "label": "APP_MAP_RESPAWN_FACING", "type": &"enum", "default": "1", "group": group, "script": script,
			"options": ["APP_MAP_RESPAWN_FACING_KEEP", "APP_EVENT_DOWN", "APP_EVENT_UP", "APP_EVENT_LEFT", "APP_EVENT_RIGHT"]},
	]


## The Wild Pokémon tab of the Maps module (wide: the map is hidden): the open map's wild Pokémon
## (`TEncountersPanel`).
func create_map_editor_panel(tab_id: StringName, project_path: String, map: TEditorMap) -> Control:
	if tab_id == ZONES_TAB:
		if map == null:
			return null
		var zones: TCaptureZonesPanel = TCaptureZonesPanel.new(project_path, map)
		zones.size_flags_vertical = Control.SIZE_EXPAND_FILL
		return zones
	if tab_id != SPECIES_TAB:
		return create_editor_panel(tab_id, project_path)
	var panel: TEncountersPanel = TEncountersPanel.new(project_path, map)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return panel


## The Data module's marts (`TMartsPanel`), the Trainers module (`TTrainersPanel`), and the
## Creatures module: the species sheet (`TCreaturesPanel`, with the species graphics as a page).
func create_editor_panel(tab_id: StringName, project_path: String) -> Control:
	if tab_id == MARTS_TAB:
		return TMartsPanel.new(project_path)
	if tab_id == TRAINERS_TAB:
		return TTrainersPanel.new(project_path)
	if tab_id == CLASSES_TAB:
		return TTrainerClassesPanel.new(project_path)
	if tab_id == MUSIC_TAB:
		return TBattleMusicPanel.new(project_path)
	if tab_id == CREATURES_TAB:
		return TCreaturesPanel.new(project_path)
	return null


func project_templates() -> Array[Dictionary]:
	return [{"id": TEMPLATE_ID, "name": "Pokémon B2W2", "description": description,
		"overlays": [["res://templates/pokebw2", "."], ["res://addons/tessera_pokebw2", "addons/tessera_pokebw2"]],
		"screens": SCREENS, "art": ART, "settings": SETTINGS,
		"remove": ["maps/start_map.tscn", "maps/start_map.tres", "tilesets/base_tiles.tres"]}]


