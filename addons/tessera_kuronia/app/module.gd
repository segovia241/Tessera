extends TAppModule
## Kuronia's project template in Tessera's new project dialog: the Pokémon B2W2 template with this
## folder copied in, Kuronia's screens as the game's (`SCREENS`: the night title, its menu with the
## save's previews, the pause menu and the party it turns into, the battle, the Pokédex, the DexNav, the bag, the PC boxes, the save screen, the C-Gear connection screen, the professor's introduction ending in Pueblo Farol (`trailer_town`, the truck while the
## game has no such map), and the rules
## screen New Game opens first (`START_SCREEN`); ejected to the project's `screens/` like the module's screens) and
## Kuronia's texts loaded, its game flags' defaults (`FLAGS`), its field obstacles' sheets
## (`OBSTACLE_SHEETS`), its screen effects with a darker night (`EFFECTS_SCENE`, through
## `tessera/effects/scene`), and the game files of `template/` over the template's (`data/step_effects.json`:
## the step effects cut from Kuronia's own tiles, `art/step_effects/`; the template keeps Emerald's; the four
## trailer maps with their tile set, people and Pokémon, `maps/trailer_*.tscn`), and a touch pad that
## also shows Y, the field's `sneak` button. It lives in this folder,
## so deleting `addons/tessera_kuronia/` takes it out of Tessera too. The project does not get this
## file: it is an app script and the game has no app.

const TEMPLATE_ID: StringName = &"kuronia"
const POKEMON_MODULE: String = "res://app/modules/pokebw2/module.gd"
const FOLDER: String = "res://addons/tessera_kuronia"
## Kuronia's screen effects: the runtime's with a darker night (`TScreenEffects.SCENE_SETTING`).
const EFFECTS_SCENE: String = "res://addons/tessera_kuronia/effects/kuronia_screen_effects.tscn"
## The C-Gear's shortcut on the field (`TBw2LinkShortcut`): L or the button at the top right.
const LINK_SHORTCUT_SCENE: String = "res://addons/tessera_kuronia/screens/link/kuronia_cgear_shortcut.tscn"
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
	"bag": "res://addons/tessera_kuronia/screens/bag/kuronia_bag_screen.tscn",
	"box": "res://addons/tessera_kuronia/screens/box/kuronia_box_screen.tscn",
	"save": "res://addons/tessera_kuronia/screens/save/kuronia_save_screen.tscn",
	"bw2_intro": "res://addons/tessera_kuronia/screens/intro/kuronia_intro_screen.tscn",
	"link": "res://addons/tessera_kuronia/screens/link/kuronia_cgear_screen.tscn",
}
## New Game opens the rules screen first (`TBw2ChallengeScreen`), which goes on to the opening.
const START_SCREEN: String = "challenge"
const TRANSLATIONS: PackedStringArray = [
	"res://addons/tessera_kuronia/i18n/kuronia.en.translation",
	"res://addons/tessera_kuronia/i18n/kuronia.es.translation",
]
## Game flag defaults of Kuronia's projects (`tessera/flags/<name>`): field moves are used by a party
## Pokémon that can learn them, without knowing them (TRAILER.md, block 10), surfing is faster with
## the run button held (the owner's request; B2W2 surfs at one speed), and the pause menu's Pokémon,
## Pokédex, DexNav, Map, PC boxes and Link start hidden until the game's scripts turn their flags on
## (`setflag(FLAG_SYS_POKEDEX_GET)`; the menu's `entry_flags`).
const FLAGS: Dictionary[String, String] = {"FLAG_FIELD_MOVES_WITHOUT_LEARNING": "true", "FLAG_SURF_RUN": "true",
		"FLAG_SYS_POKEMON_GET": "false", "FLAG_SYS_POKEDEX_GET": "false", "FLAG_SYS_DEXNAV_GET": "false",
		"FLAG_SYS_TOWN_MAP_GET": "false", "FLAG_SYS_PC_GET": "false", "FLAG_SYS_LINK_GET": "false"}
## Sheets of the field obstacles of Kuronia's projects (`tessera/field/obstacle_sheets/<kind>`, read by
## `TBw2Obstacles.default_sheet`), made from Kuronia's tile sheet by `tools/make_field_obstacles.py`. The
## tree Cut cuts down stays the Pokémon template's: the tile sheet has none that fits one cell.
const OBSTACLE_SHEETS: Dictionary[String, String] = {
	"rock_smash": "res://addons/tessera_kuronia/art/field/rock_smash_rock.png",
	"strength_boulder": "res://addons/tessera_kuronia/art/field/strength_boulder.png",
}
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
	template["webrtc"] = true
	var overlays: Array = template.get("overlays", []) as Array
	overlays.append([FOLDER, "addons/tessera_kuronia"])
	overlays.append([FOLDER.path_join("template"), "."])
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
	tessera = (settings.get("tessera", {}) as Dictionary).duplicate()
	for flag_name: String in FLAGS:
		tessera["flags/" + flag_name] = FLAGS[flag_name]
	for kind: String in OBSTACLE_SHEETS:
		tessera["field/obstacle_sheets/" + kind] = "\"%s\"" % OBSTACLE_SHEETS[kind]
	tessera["effects/scene"] = "\"%s\"" % EFFECTS_SCENE
	tessera["link/shortcut_scene"] = "\"%s\"" % LINK_SHORTCUT_SCENE
	tessera["input/touch/visible_buttons"] = str(TesseraTouchPad.DEFAULT_BUTTONS | (1 << TPad.Y))
	settings["tessera"] = tessera
	template["settings"] = settings
	var remove: Array = template.get("remove", []) as Array
	remove.append_array(Array(APP_ONLY))
	template["remove"] = remove
	return [template]
