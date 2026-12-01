extends TTest
## `TGameLoading`: the tasks run once each, before what the player chose, behind the screen
## `loading` when one is registered (the Pokémon module's), which closes when done; without a
## screen everything runs at once. `TGameBoot.begin` runs the plain boot scripts, loads the scenes
## reached from the title and compiles the late ones on its loader thread.

const SCENE: String = "res://addons/tessera_pokebw2/screens/loading/bw2_loading_screen.tscn"

static var order: PackedStringArray = PackedStringArray()


static func task_a() -> void:
	order.append("a")


static func task_b() -> void:
	order.append("b")


static func chosen() -> void:
	order.append("then")


func run() -> void:
	TGameScreens.close_all()
	TGameBoot.reset()
	TGameLoading.reset()
	TGameBoot.ensure()
	check(TGameScreens.has(TGameLoading.SCREEN_ID), "the Pokémon module registers the screen loading")
	check_eq(TGameScreens.scene_path(TGameLoading.SCREEN_ID), SCENE, "with its scene")
	check(TGameBoot.is_complete(), "ensure() runs every boot script, the late ones too")
	await _test_with_screen()
	_test_without_screen()
	await _test_begin()
	TGameScreens.close_all()


func _test_with_screen() -> void:
	TGameLoading.reset()
	order.clear()
	TGameLoading.register_task(task_a)
	TGameLoading.register_task(task_b)
	TGameLoading.register_task(task_a)
	check(TGameLoading.is_pending(), "tasks not yet run are pending")
	TGameLoading.run(self, chosen)
	var screen: TGameScreen = TGameScreens.top()
	check(screen is TLoadingScreen and screen.screen_id == TGameLoading.SCREEN_ID, "run() opens the loading screen")
	check(order.is_empty(), "and nothing runs before it shows")
	var label: Label = screen.get_node_or_null("Text") as Label if screen != null else null
	check(label != null and label.text == "BW2LOADING_TEXT", "the screen shows its text key")
	var icon: AnimatedSprite2D = screen.get_node_or_null("WaitIcon") as AnimatedSprite2D if screen != null else null
	check(icon != null and icon.sprite_frames.get_frame_count(&"default") == 8, "and the wait icon's 8 frames")
	check(await _until_loaded(), "the loading screen closes within 600 frames")
	check_eq(",".join(order), "a,b,then", "each task once, in order, then what was chosen")
	check(not TGameScreens.is_warming(), "after warming every screen's scene")
	check(not TGameLoading.is_pending(), "nothing is left to load")
	TGameLoading.run(self, chosen)
	await _until_loaded()
	check_eq(",".join(order), "a,b,then,then", "a second run only calls what was chosen")


## `begin()` runs the plain boot scripts at once and the late ones when their thread has loaded
## them; before it starts the thread it loads the scenes reached from the title.
func _test_begin() -> void:
	TGameBoot.reset()
	TGameBoot.begin()
	var plain: PackedStringArray = TGameBoot.booted()
	var late_ran: bool = false
	for path: String in plain:
		late_ran = late_ran or path.get_file().begins_with(TGameBoot.LATE_SCRIPT_NAME)
	check(not plain.is_empty() and not late_ran, "begin() runs the plain boot scripts at once and no late one")
	check(not TGameBoot.is_complete(), "the late ones are still to run")
	check(TSave.get_section(&"pokebw2.boxes") != null and TSave.get_section(&"pokebw2.party") != null, "every save section is registered by the plain ones")
	for id: StringName in [TGameLoading.SCREEN_ID, TTitleMenu.SCREEN_ID, TTitleMenu.OPTIONS]:
		check(TGameScreens._scenes.has(TGameScreens.scene_path(id)), "the scene of %s is loaded before the thread starts" % id)
	for i: int in 1200:
		await process_frame
		if TGameBoot.is_complete():
			break
	check(TGameBoot.is_complete(), "the late boot scripts run when their thread has loaded them")
	var all: PackedStringArray = TGameBoot.booted()
	check(all.size() > plain.size() and all[-1].get_file().begins_with(TGameBoot.LATE_SCRIPT_NAME), "after every plain one")
	TGameBoot.reset()
	TGameBoot.begin()
	TGameBoot.ensure()
	check(TGameBoot.is_complete(), "ensure() right after begin() waits for the thread and finishes")
	TGameBoot.reset()
	TGameBoot.begin()
	TGameBoot.stop_loading()
	check(TGameBoot.is_complete(), "stop_loading() (the game closing) waits for the thread too")


func _until_loaded() -> bool:
	for i: int in 600:
		await process_frame
		if not TGameScreens.is_open(TGameLoading.SCREEN_ID):
			return true
	return false


func _test_without_screen() -> void:
	TGameScreens.unregister(TGameLoading.SCREEN_ID)
	TGameScreens.warm()
	TGameLoading.reset()
	order.clear()
	TGameLoading.register_task(task_b)
	TGameLoading.run(self, chosen)
	check_eq(",".join(order), "b,then", "without a loading screen everything runs at once")
	check(not TGameScreens.is_warming(), "the screens' scenes too")
	check(not TGameScreens.any_open(), "and no screen opens")
	TGameScreens.register(TGameLoading.SCREEN_ID, SCENE)
