class_name TNameInput
extends RefCounted
## Opening the text entry (screen `name_input`) for common cases, and the pictures it can show.
## A picture source turns an argument into what is shown next to the text: the runtime knows
## `character` (a character sheet, a path, or `true` for the player on the current map: it walks in
## place); a module adds its own (`pokemon`, `species`). A source is a named static function
## `func(value: Variant) -> Dictionary` returning `{"node": Node}` and optionally `"text"` (what
## pressing the picture writes) and `"name"` (for the prompt's `{name}`).

const PLAYER_MAX_LENGTH: int = 7
const NICKNAME_MAX_LENGTH: int = 10
const BOX_MAX_LENGTH: int = 8
const CHARACTER: String = "character"
const CHARACTER_SCENE: String = "res://addons/tessera_runtime/screens/name_input/character_picture.tscn"

static var _sources: Dictionary[String, Callable] = {}


static func register_picture_source(arg: String, builder: Callable) -> void:
	_sources[arg] = builder


static func unregister_picture_source(arg: String) -> void:
	_sources.erase(arg)


static func has_picture_source(arg: String) -> bool:
	return _sources.has(arg)


## The picture `args` asks for through a source, or an empty dictionary.
static func picture_for(screen_args: Dictionary) -> Dictionary:
	for arg: String in _sources:
		if screen_args.has(arg) and screen_args[arg] != null:
			var built: Variant = _sources[arg].call(screen_args[arg])
			if built is Dictionary and (built as Dictionary).get("node") is Node:
				return built as Dictionary
	return {}


## The player's name: the player's character walking in place. `sheet` is a texture or path; empty
## uses the player on the current map.
static func ask_player_name(tree: SceneTree, current: String = "", sheet: Variant = true) -> TGameScreen:
	return TGameScreens.open(tree, TNameInputScreen.SCREEN_ID, {"prompt": "NAME_INPUT_PROMPT", "max_length": PLAYER_MAX_LENGTH, "text": current, CHARACTER: sheet, "remember": "player"})


## A PC box name.
static func ask_box_name(tree: SceneTree, current: String) -> TGameScreen:
	return TGameScreens.open(tree, TNameInputScreen.SCREEN_ID, {"prompt": "NAME_INPUT_PROMPT_BOX", "max_length": BOX_MAX_LENGTH, "text": current, "default": current, "remember": "box"})


static func register() -> void:
	register_picture_source(CHARACTER, character_picture)


static func character_picture(value: Variant) -> Dictionary:
	var sheet: Texture2D = null
	if value is Texture2D:
		sheet = value as Texture2D
	elif (value is String or value is StringName) and ResourceLoader.exists(str(value)):
		sheet = load(str(value)) as Texture2D
	elif value is bool and bool(value):
		sheet = player_sheet()
	if sheet == null:
		return {}
	var node: TCharacterPicture = (load(CHARACTER_SCENE) as PackedScene).instantiate() as TCharacterPicture
	node.sheet = sheet
	return {"node": node}


## The sheet of the first player on the current map, or null.
static func player_sheet() -> Texture2D:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene: Node = tree.current_scene if tree != null else null
	if scene == null:
		return null
	for node: Node in scene.find_children("*", "TesseraPlayer", true, false):
		var player: TesseraPlayer = node as TesseraPlayer
		if player != null and player.sheet != null:
			return player.sheet
	return null
