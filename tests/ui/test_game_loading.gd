extends TTest
## `TGameLoading`: the tasks run once each, before what the player chose, behind the screen
## `loading` when one is registered (the Pokémon module's), which closes when done; without a
## screen everything runs at once. `TGameBoot.begin` runs only the plain boot scripts; the loading
## screen compiles the late ones on a loader thread (`load_late`).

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
	var label: Label = screen.get_node_or_null("Content/Text") as Label if screen != null else null
	check(label != null and label.text == "BW2LOADING_TEXT", "the screen shows its text key")
	var icon: AnimatedSprite2D = screen.get_node_or_null("Content/WaitIcon") as AnimatedSprite2D if screen != null else null
	check(icon != null and icon.sprite_frames.get_frame_count(&"default") == 8, "and the wait icon's 8 frames")
	var loading: TLoadingScreen = screen as TLoadingScreen
	check(loading != null and loading.content == screen.get_node_or_null("Content"), "its text and icon are the content that fades out")
	check(is_zero_approx(screen.modulate.a) and not screen.opaque, "it starts transparent over the screen below, to fade in")
	var appeared: bool = false
	var covered: bool = false
	for i: int in 600:
		await process_frame
		appeared = appeared or (is_instance_valid(screen) and is_equal_approx(screen.modulate.a, 1.0))
		covered = covered or TLoadingScreen.is_covering(self)
		if not TGameScreens.is_open(TGameLoading.SCREEN_ID):
			break
	check(appeared, "it fades in fully")
	check(covered and TLoadingScreen.is_covering(self), "a black cover is over the game when it closes")
	for i: int in 90:
		await process_frame
		if not TLoadingScreen.is_covering(self):
			break
	check(not TLoadingScreen.is_covering(self), "and the cover fades out and goes")
	check(await _until_loaded(), "the loading screen closes within 600 frames")
	check_eq(",".join(order), "a,b,then", "each task once, in order, then what was chosen")
	check(not TGameScreens.is_warming(), "after warming every screen's scene")
	check(not TGameLoading.is_pending(), "nothing is left to load")
	TGameLoading.run(self, chosen)
	await _until_loaded()
	check_eq(",".join(order), "a,b,then,then", "a second run only calls what was chosen")


## `begin()` runs only the plain boot scripts; `load_late()` (the loading screen) compiles the late
## ones on a thread and runs them when loaded.
func _test_begin() -> void:
	TGameBoot.reset()
	TGameBoot.begin()
	var plain: PackedStringArray = TGameBoot.booted()
	var late_ran: bool = false
	for path: String in plain:
		late_ran = late_ran or path.get_file().begins_with(TGameBoot.LATE_SCRIPT_NAME)
	check(not plain.is_empty() and not late_ran, "begin() runs the plain boot scripts and no late one")
	check(TSave.get_section(&"pokebw2.boxes") != null and TSave.get_section(&"pokebw2.party") != null, "every save section is registered by the plain ones")
	for i: int in 30:
		await process_frame
	check(not TGameBoot.is_complete() and TGameBoot.booted().size() == plain.size(), "and nothing more loads on its own while the title shows")
	TGameBoot.load_late()
	check(not TGameBoot.is_complete(), "load_late() returns while its thread compiles")
	for i: int in 1200:
		await process_frame
		if TGameBoot.is_complete():
			break
	check(TGameBoot.is_complete(), "the late boot scripts run when their thread has loaded them")
	var all: PackedStringArray = TGameBoot.booted()
	check(all.size() > plain.size() and all[-1].get_file().begins_with(TGameBoot.LATE_SCRIPT_NAME), "after every plain one")
	TGameBoot.reset()
	TGameBoot.load_late()
	TGameBoot.ensure()
	check(TGameBoot.is_complete(), "ensure() right after load_late() waits for the thread and finishes")
	TGameBoot.reset()
	TGameBoot.load_late()
	TGameBoot.stop_loading()
	check(TGameBoot.is_complete(), "stop_loading() (the game closing) waits for the thread too")
	TGameBoot.reset()
	TGameLoading.reset()
	order.clear()
	TGameBoot.begin()
	TGameLoading.run(self, chosen)
	check(TGameScreens.is_open(TGameLoading.SCREEN_ID) and not TGameBoot.is_complete(), "run() from the title opens the loading screen with the late ones still to load")
	check(await _until_loaded(), "which closes")
	check(TGameBoot.is_complete() and not TGameScreens.is_warming() and ",".join(order) == "then", "only once the late boot scripts ran and the screens are warmed")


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
