extends SceneTree
## Shows the in-game menu over a map and the bag in its pockets and states, and saves a PNG of
## each (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_bag.gd -- <output folder> [es]
## `menu*.png` and `bag*.png` are what the ids `start_menu` and `bag` open (the module's when it is
## in the build), `plain*.png` the runtime's own scenes. Saves go to a scratch folder.

const PLAIN_BAG: String = "res://addons/tessera_runtime/screens/bag/bag_screen.tscn"
const PLAIN_MENU: String = "res://addons/tessera_runtime/screens/start_menu/start_menu_screen.tscn"
const ITEMS: Dictionary[String, int] = {
	"potion": 12, "superpotion": 3, "hyperpotion": 1, "fullrestore": 2, "antidote": 5, "parlyzheal": 1, "revive": 4,
	"pokeball": 20, "greatball": 5, "repel": 3, "escaperope": 1, "rarecandy": 2, "leftovers": 1, "choiceband": 1,
	"oranberry": 6, "sitrusberry": 2, "tm26": 1, "hm01": 1, "bicycle": 1, "townmap": 1,
}

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/menu")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	TLocale.set_locale(args[1] if args.size() > 1 else "en")
	TGameBoot.ensure()
	TSave.new_game()
	var bag: TBag = TBag.current()
	for id: String in ITEMS:
		bag.add(StringName(id), ITEMS[id])
	bag.set_registered(&"bicycle", true)
	bag.set_money(31415)
	var map: TesseraMap = TScriptFixtures.town()
	root.add_child(map)
	current_scene = map
	for i: int in 10:
		await physics_frame
	TGameScreens.close_all()
	var menu: TStartMenuScreen = TGameScreens.open(self, TStartMenu.SCREEN_ID) as TStartMenuScreen
	await _shot("menu")
	_press(menu, TPad.DPAD_DOWN)
	await _shot("menu_bag")
	var screen: TBagScreen = menu.open(TBagScreen.SCREEN_ID) as TBagScreen
	await _bag("bag", screen)
	TGameScreens.close_all()
	TSave.state().set_var(&"player_gender", 1)
	var girl: TBagScreen = TGameScreens.open(self, TBagScreen.SCREEN_ID, {"pocket": "medicine"}) as TBagScreen
	await _shot("bag_girl")
	girl.close()
	TSave.state().set_var(&"player_gender", 0)
	var give: TBagScreen = TGameScreens.open(self, TBagScreen.SCREEN_ID, {"mode": "give", "pokemon": 0, "pocket": "items"}) as TBagScreen
	await _shot("bag_give")
	give.close()
	if TGameScreens.scene_path(TStartMenu.SCREEN_ID) != PLAIN_MENU:
		var plain_menu: TStartMenuScreen = (load(PLAIN_MENU) as PackedScene).instantiate() as TStartMenuScreen
		TGameScreens.push(self, plain_menu, TStartMenu.SCREEN_ID)
		await _shot("plain_menu")
		plain_menu.close()
	if TGameScreens.scene_path(TBagScreen.SCREEN_ID) != PLAIN_BAG:
		var plain: TBagScreen = (load(PLAIN_BAG) as PackedScene).instantiate() as TBagScreen
		TGameScreens.push(self, plain, TBagScreen.SCREEN_ID, {"pocket": "items"})
		await _bag("plain", plain)
	TGameScreens.close_all()
	quit()


func _bag(prefix: String, screen: TBagScreen) -> void:
	screen.show_pocket(0, 0)
	await _shot(prefix + "_items")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	await _shot(prefix + "_actions")
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.DPAD_DOWN)
	_press(screen, TPad.A)
	_press(screen, TPad.DPAD_UP)
	_press(screen, TPad.DPAD_UP)
	await _shot(prefix + "_toss")
	_press(screen, TPad.B)
	for i: int in screen.pocket_ids.size() - 1:
		_press(screen, TPad.DPAD_RIGHT)
		await _shot("%s_pocket%d" % [prefix, i + 2])


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _shot(shot_name: String) -> void:
	for i: int in 20:
		await process_frame
	var host: TesseraScreenHost = TGameScreens.host()
	RenderingServer.force_draw()
	var image: Image = root.get_texture().get_image()
	if image == null or image.is_invisible():
		image = host.viewport.get_texture().get_image()
	image.save_png(out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
