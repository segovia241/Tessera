extends SceneTree
## Shows the text entry screen and the gender selection through the shared `TesseraScreenHost`
## and saves a PNG of every page and state (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_name_input.gd -- <output folder> [name|gender]
## `name_*.png` and `gender_*.png` are the screens the ids open (the module's when it is in the
## build), `plain_name_*.png` and `plain_gender_*.png` the runtime's own scenes.

const PLAIN_NAME: String = "res://addons/tessera_runtime/screens/name_input/name_input_screen.tscn"
const PLAIN_GENDER: String = "res://addons/tessera_runtime/screens/gender_select/gender_select_screen.tscn"
const BOX_ICON: String = "res://addons/tessera_pokebw2/art/bw2/ui/name_input/icon_box.png"

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/name_input")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	var only: String = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TLocale.set_locale("en")
	TGameBoot.ensure()
	if only != "gender":
		await _name_input("name", "")
		if TGameScreens.scene_path(TNameInputScreen.SCREEN_ID) != PLAIN_NAME:
			await _name_input("plain_name", PLAIN_NAME)
	if only != "name" and TGameScreens.has(TGenderSelectScreen.SCREEN_ID):
		await _gender("gender", "")
		if TGameScreens.scene_path(TGenderSelectScreen.SCREEN_ID) != PLAIN_GENDER:
			await _gender("plain_gender", PLAIN_GENDER)
	TGameScreens.close_all()
	TSettings.clear()
	quit()


func _open(id: StringName, scene: String, screen_args: Dictionary) -> TGameScreen:
	if scene.is_empty():
		return TGameScreens.open(self, id, screen_args)
	var screen: TGameScreen = (load(scene) as PackedScene).instantiate() as TGameScreen
	return TGameScreens.push(self, screen, id, screen_args)


func _name_input(prefix: String, scene: String) -> void:
	var screen: TNameInputScreen = _open(TNameInputScreen.SCREEN_ID, scene, {"max_length": 7, "default": "Nate"}) as TNameInputScreen
	await _shot(prefix + "_upper")
	for character: String in ["M", "W"]:
		screen.key_of(character).pressed.emit()
	await _shot(prefix + "_typed", 6)
	screen.switch_page(1)
	await _shot(prefix + "_lower")
	for character: String in ["m", "w", "ñ", "á"]:
		screen.key_of(character).pressed.emit()
	screen.select_item(screen.key_of("m"))
	await _shot(prefix + "_lower_typed")
	screen.key_of("a").pressed.emit()
	await _shot(prefix + "_full")
	screen.switch_page(2)
	await _shot(prefix + "_symbols")
	screen.switch_page(3)
	await _shot(prefix + "_qwerty")
	screen.toggle_shift()
	screen.select_item(screen.key_of_kind(TNameInputKey.Kind.SPACE))
	await _shot(prefix + "_qwerty_shift")
	TLocale.set_locale("es")
	screen.select_item(screen.key_of_kind(TNameInputKey.Kind.DELETE))
	await _shot(prefix + "_qwerty_es")
	screen.close()
	screen = _open(TNameInputScreen.SCREEN_ID, scene, {"max_length": 0, "allow_empty": true}) as TNameInputScreen
	await _shot(prefix + "_es_empty")
	TLocale.set_locale("en")
	screen.close()
	var picture: Texture2D = load(BOX_ICON) as Texture2D if ResourceLoader.exists(BOX_ICON) else null
	screen = _open(TNameInputScreen.SCREEN_ID, scene, {"prompt": "NAME_INPUT_PROMPT_BOX", "max_length": 8, "text": "Box 1", "picture": picture, "page": &"lower"}) as TNameInputScreen
	await _shot(prefix + "_box")
	screen.close()
	screen = _open(TNameInputScreen.SCREEN_ID, scene, {"prompt": "NAME_INPUT_PROMPT_TEXT", "max_length": 40, "text": "Welcome to"}) as TNameInputScreen
	await _shot(prefix + "_long")
	for character: String in " NEW MAWMAW TOWN, THE HOME OF".split(""):
		screen.type_character(character)
	await _shot(prefix + "_long_scrolled")
	screen.close()
	screen = _open(TNameInputScreen.SCREEN_ID, scene, {"max_length": 7}) as TNameInputScreen
	screen.confirm()
	await _shot(prefix + "_message")
	screen.close()
	screen = _open(TNameInputScreen.SCREEN_ID, scene, {"max_length": 4, "pages": [&"symbols"], "prompt": "NAME_INPUT_PROMPT_TEXT"}) as TNameInputScreen
	await _shot(prefix + "_one_page")
	screen.close()


func _gender(prefix: String, scene: String) -> void:
	var screen: TGenderSelectScreen = _open(TGenderSelectScreen.SCREEN_ID, scene, {}) as TGenderSelectScreen
	await _shot(prefix + "_opening", 12)
	await _shot(prefix + "_first", 150)
	_press(screen, TPad.DPAD_RIGHT)
	await _shot(prefix + "_second", 60)
	_press(screen, TPad.A)
	await _shot(prefix + "_confirm", 90)
	TLocale.set_locale("es")
	await _shot(prefix + "_confirm_es", 4)
	TLocale.set_locale("en")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	await _shot(prefix + "_back", 90)
	screen.close()
	screen = _open(TGenderSelectScreen.SCREEN_ID, scene, {"confirm": false, "selected": &"girl"}) as TGenderSelectScreen
	await _shot(prefix + "_start_second", 150)
	screen.close()


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _shot(name: String, frames: int = 30) -> void:
	await create_timer(frames / 60.0).timeout
	await process_frame
	await process_frame
	var host: TesseraScreenHost = TGameScreens.host()
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_invisible():
		print("%s: the window is not being drawn (locked or hidden session); saving the host's content scaled instead" % name)
		image = host.viewport.get_texture().get_image()
		var shown: Vector2i = Vector2i(host.content_rect().size)
		image.resize(shown.x, shown.y, Image.INTERPOLATE_NEAREST)
	image.save_png(out.path_join(name + ".png"))
	print("saved %s" % name)
