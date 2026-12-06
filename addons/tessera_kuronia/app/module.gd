extends TAppModule
## Kuronia's project template in Tessera's new project dialog: the Pokémon B2W2 template with this
## folder copied in, Kuronia's screens as the game's (`SCREENS`: the night title, its menu with the
## save's previews, the pause menu and the party it turns into, the battle, the Pokédex, and the rules screen New
## Game opens first (`START_SCREEN`); ejected to the project's `screens/` like the module's screens) and
## Kuronia's texts loaded. It lives in this folder,
## so deleting `addons/tessera_kuronia/` takes it out of Tessera too. The project does not get this
## file: it is an app script and the game has no app.

const TEMPLATE_ID: StringName = &"kuronia"
const POKEMON_MODULE: String = "res://app/modules/pokebw2/module.gd"
const FOLDER: String = "res://addons/tessera_kuronia"
## Screen id -> Kuronia's scene for it.
const SCREENS: Dictionary[String, String] = {
	"title": "res://addons/tessera_kuronia/screens/title_night/kuronia_night_title_screen.tscn",
	"title_menu": "res://addons/tessera_kuronia/screens/title_night/kuronia_night_title_menu.tscn",
	"start_menu": "res://addons/tessera_kuronia/screens/start_menu/kuronia_start_menu.tscn",
	"party": "res://addons/tessera_kuronia/screens/party/kuronia_party_screen.tscn",
	"battle": "res://addons/tessera_kuronia/screens/battle/kuronia_battle_screen.tscn",
	"challenge": "res://addons/tessera_kuronia/screens/challenge/kuronia_challenge_screen.tscn",
	"capture_zones": "res://addons/tessera_kuronia/screens/zones/kuronia_zones_screen.tscn",
	"pokedex": "res://addons/tessera_kuronia/screens/pokedex/kuronia_pokedex_screen.tscn",
	"dexnav": "res://addons/tessera_kuronia/screens/dexnav/kuronia_dexnav_screen.tscn",
}
## New Game opens the rules screen first (`TBw2ChallengeScreen`), which goes on to the opening.
const START_SCREEN: String = "challenge"
const TRANSLATIONS: PackedStringArray = [
	"res://addons/tessera_kuronia/i18n/kuronia.en.translation",
	"res://addons/tessera_kuronia/i18n/kuronia.es.translation",
]
## The app's own files of this folder, left out of the project.
const APP_ONLY: PackedStringArray = ["addons/tessera_kuronia/app/module.gd", "addons/tessera_kuronia/app/module.gd.uid"]


func _init() -> void:
	id = &"kuronia"
	display_name = "Kuronia"
	description = "KURONIA_TEMPLATE_HINT"
	for path: String in TRANSLATIONS:
		var translation: Translation = load(path) as Translation
		if translation != null:
			TranslationServer.add_translation(translation)


func applies_to(project_path: String) -> bool:
	return DirAccess.dir_exists_absolute(project_path.path_join("addons/tessera_kuronia"))


func project_templates() -> Array[Dictionary]:
	var script: Script = load(POKEMON_MODULE) as Script
	if script == null:
		return []
	var pokemon: TAppModule = script.new() as TAppModule
	var bases: Array[Dictionary] = pokemon.project_templates() if pokemon != null else ([] as Array[Dictionary])
	if bases.is_empty():
		return []
	var template: Dictionary = bases[0].duplicate(true)
	template["id"] = TEMPLATE_ID
	template["name"] = "Pokémon Kuronia"
	template["description"] = description
	var overlays: Array = template.get("overlays", []) as Array
	overlays.append([FOLDER, "addons/tessera_kuronia"])
	template["overlays"] = overlays
	var screens: Dictionary = (template.get("screens", {}) as Dictionary).duplicate()
	for screen_id: String in SCREENS:
		screens[screen_id] = SCREENS[screen_id]
	template["screens"] = screens
	var settings: Dictionary = (template.get("settings", {}) as Dictionary).duplicate(true)
	var tessera: Dictionary = settings.get("tessera", {}) as Dictionary
	tessera["game/start"] = "\"%s\"" % START_SCREEN
	settings["tessera"] = tessera
	var i18n: Dictionary = settings.get("internationalization", {}) as Dictionary
	var list: String = str(i18n.get("locale/translations", "PackedStringArray()")).trim_suffix(")")
	for path: String in TRANSLATIONS:
		list += ("" if list.ends_with("(") else ", ") + "\"%s\"" % path
	i18n["locale/translations"] = list + ")"
	settings["internationalization"] = i18n
	template["settings"] = settings
	var remove: Array = template.get("remove", []) as Array
	remove.append_array(Array(APP_ONLY))
	template["remove"] = remove
	return [template]
