extends TTest

const TEST_SCENE: String = "res://tests/ui/scene_lib/title_test_scene.tscn"
const PLAIN_SCENE: String = "res://addons/tessera_runtime/screens/title/title_screen.tscn"
const BOOT_SCENE: String = "res://addons/tessera_runtime/screens/title/title_boot.tscn"
const MODULE_BOOT: String = "res://addons/tessera_pokebw2/screens/title/tessera_boot.gd"
const MODULE_SCENE: String = "res://addons/tessera_pokebw2/screens/title/emerald_title_screen.tscn"
const SETTING: String = "tessera/screens/title"

var scratch: String = ""
var saved_directory: String = ""
var phases: Array[TTitleScreen.Phase] = []


func run() -> void:
	scratch = OS.get_environment("HOME").path_join(".cache/tessera_tests/title")
	saved_directory = TSave.directory
	TSave.directory = scratch.path_join("title_saves")
	TSave.delete_slot(0)
	TSettings.user_path = scratch.path_join("title_settings.cfg")
	TGameScreens.close_all()
	TGameBoot.reset()
	TGameBoot.ensure()
	_test_registry()
	await _test_flow()
	await _test_skip_by_pad()
	await _test_return()
	await _test_pointer()
	await _test_idle_replay()
	await _test_without_animations()
	await _test_plain_scene()
	await _test_boot_scene()
	if ResourceLoader.exists(MODULE_BOOT):
		await _test_module_scene()
	ProjectSettings.set_setting(SETTING, null)
	TGameScreens.close_all()
	TGameBoot.reset()
	TSave.directory = saved_directory


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _press(screen: TGameScreen, button: int) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(button)
	press.pressed = true
	screen._unhandled_input(press)


func _click(at: Vector2) -> void:
	var viewport: SubViewport = TGameScreens.host().viewport
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		viewport.push_input(click, true)


func _on_phase(phase: TTitleScreen.Phase) -> void:
	phases.append(phase)


func _until(screen: TTitleScreen, phase: TTitleScreen.Phase) -> void:
	for i: int in 600:
		if not is_instance_valid(screen) or screen.phase == phase:
			return
		await process_frame


func _open_test() -> TTitleScreen:
	ProjectSettings.set_setting(SETTING, TEST_SCENE)
	phases.clear()
	var screen: TTitleScreen = TGameScreens.open(self, TTitleScreen.SCREEN_ID) as TTitleScreen
	if screen != null:
		phases.append(screen.phase)
		screen.phase_changed.connect(_on_phase)
	return screen


func _test_registry() -> void:
	check(TGameScreens.has(TTitleScreen.SCREEN_ID), "registry: the title has a scene")
	check(TGameBoot.booted().has("res://addons/tessera_runtime/screens/title/tessera_boot.gd"), "registry: the title's boot script ran")
	if not ResourceLoader.exists(MODULE_BOOT):
		check_eq(TGameScreens.scene_path(TTitleScreen.SCREEN_ID), PLAIN_SCENE, "registry: without the module the plain title opens")


func _test_flow() -> void:
	var screen: TTitleScreen = await _open_test()
	check(screen != null and screen.scene_file_path == TEST_SCENE, "flow: the project setting chooses the scene")
	if screen == null:
		return
	check_eq(screen.phase, TTitleScreen.Phase.INTRO, "flow: it starts with the intro")
	check_eq(screen.animations.current_animation, "intro", "flow: the intro animation plays")
	await _until(screen, TTitleScreen.Phase.ENTER)
	check_eq(screen.phase, TTitleScreen.Phase.ENTER, "flow: the entrance follows the intro by itself")
	check_eq(screen.animations.current_animation, "title_enter", "flow: the entrance animation plays")
	await _until(screen, TTitleScreen.Phase.TITLE)
	check_eq(phases, [TTitleScreen.Phase.INTRO, TTitleScreen.Phase.ENTER, TTitleScreen.Phase.TITLE] as Array[TTitleScreen.Phase], "flow: then the title waits")
	screen.idle_seconds = 0.0
	check_eq(screen.animations.current_animation, "title", "flow: the title animation loops")
	_press(screen, TPad.B)
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "flow: cancel does not leave the title")
	check(TGameScreens.top() == screen, "flow: and does not close it")
	_press(screen, TPad.A)
	check_eq(screen.phase, TTitleScreen.Phase.LEAVE, "flow: interact leaves the title")
	check_eq(screen.animations.current_animation, "title_leave", "flow: the way out plays")
	_press(screen, TPad.A)
	check_eq(screen.phase, TTitleScreen.Phase.LEAVE, "flow: presses on the way out do nothing")
	for i: int in 600:
		if TGameScreens.top() != screen:
			break
		await process_frame
	var menu: TGameScreen = TGameScreens.top()
	check(menu != null and menu.screen_id == TTitleMenu.SCREEN_ID, "flow: the title menu opens after the way out")
	check(TGameScreens.stack().has(screen) and not screen.visible, "flow: the title stays under it, hidden")
	if menu != null and menu != screen:
		_press(menu, TPad.B)
	await _frames(2)
	check(TGameScreens.top() == screen, "flow: cancel on the menu comes back to the title")
	check_eq(screen.phase, TTitleScreen.Phase.ENTER, "flow: which enters again without the intro")
	check_eq(screen.intro_plays, 1, "flow: the intro played once")
	TGameScreens.close_all()
	await _frames(2)


func _test_skip_by_pad() -> void:
	var screen: TTitleScreen = await _open_test()
	if screen == null:
		return
	_press(screen, TPad.B)
	check_eq(screen.phase, TTitleScreen.Phase.ENTER, "skip: any button skips the intro")
	var fade: ColorRect = screen.get_node("Fade") as ColorRect
	check(is_zero_approx(fade.color.a), "skip: the animation's reset state is applied (the fade is gone)")
	_press(screen, TPad.PLUS)
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "skip: another press skips the entrance")
	_press(screen, TPad.DPAD_DOWN)
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "skip: a direction does not leave the title")
	_press(screen, TPad.PLUS)
	check_eq(screen.phase, TTitleScreen.Phase.LEAVE, "skip: pause (start) leaves the title")
	TGameScreens.close_all()
	await _frames(2)
	ProjectSettings.set_setting(SETTING, TEST_SCENE)
	screen = TGameScreens.open(self, TTitleScreen.SCREEN_ID, {"skip_intro": true}) as TTitleScreen
	check_eq(screen.phase, TTitleScreen.Phase.ENTER, "skip: skip_intro opens on the entrance")
	check_eq(screen.intro_plays, 0, "skip: without playing the intro")
	TGameScreens.close_all()
	await _frames(2)


func _test_return() -> void:
	var screen: TTitleScreen = await _open_test()
	if screen == null:
		return
	screen.idle_seconds = 0.0
	screen.press()
	screen.press()
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "return: the title waits")
	screen.return_animation = &"title_leave"
	screen._resumed(null, null)
	check_eq(screen.phase, TTitleScreen.Phase.ENTER, "return: back from a screen it enters again")
	check_eq(screen.animations.current_animation, "title_leave", "return: with the return animation, not the entrance")
	await _until(screen, TTitleScreen.Phase.TITLE)
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "return: then the title waits again")
	screen.return_animation = &"missing"
	screen._resumed(null, null)
	check_eq(screen.animations.current_animation, "title_enter", "return: a missing return animation plays the entrance")
	TGameScreens.close_all()
	await _frames(2)


func _test_pointer() -> void:
	var screen: TTitleScreen = await _open_test()
	if screen == null:
		return
	_click(Vector2(320, 180))
	check_eq(screen.phase, TTitleScreen.Phase.ENTER, "pointer: a click skips the intro")
	_click(Vector2(10, 10))
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "pointer: a click skips the entrance")
	_click(Vector2(600, 300))
	check_eq(screen.phase, TTitleScreen.Phase.LEAVE, "pointer: a click anywhere leaves the title")
	TGameScreens.close_all()
	await _frames(2)


func _test_idle_replay() -> void:
	var screen: TTitleScreen = await _open_test()
	if screen == null:
		return
	check(is_equal_approx(screen.idle_seconds, 0.3), "idle: the test scene replays after 0.3 s")
	screen.press()
	screen.press()
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "idle: on the title")
	check(is_zero_approx(screen.idle_time), "idle: the idle time starts at zero")
	await _until(screen, TTitleScreen.Phase.INTRO)
	check_eq(screen.phase, TTitleScreen.Phase.INTRO, "idle: the intro plays again after the idle time")
	check_eq(screen.intro_plays, 2, "idle: a second time")
	check(screen.idle_time >= 0.3, "idle: once the idle time has passed (%.2f s)" % screen.idle_time)
	screen.idle_seconds = 0.0
	await _until(screen, TTitleScreen.Phase.TITLE)
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "idle: and comes back to the title")
	await _wait(0.5)
	check(screen.phase == TTitleScreen.Phase.TITLE and screen.intro_plays == 2, "idle: 0 never replays")
	TGameScreens.close_all()
	await _frames(2)


func _test_without_animations() -> void:
	var screen: TTitleScreen = TTitleScreen.new()
	TGameScreens.push(self, screen, TTitleScreen.SCREEN_ID)
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "bare: without animations the title waits at once")
	screen.press()
	var menu: TGameScreen = TGameScreens.top()
	check(menu != null and menu.screen_id == TTitleMenu.SCREEN_ID, "bare: a press opens the menu directly")
	TGameScreens.close_all()
	await _frames(2)
	screen = TTitleScreen.new()
	screen.next_screen = &"test.missing"
	TGameScreens.push(self, screen, TTitleScreen.SCREEN_ID)
	screen.press()
	check(TGameScreens.top() == screen and screen.phase == TTitleScreen.Phase.TITLE, "bare: with no next screen the title keeps waiting")
	TGameScreens.close_all()
	await _frames(2)


func _test_plain_scene() -> void:
	var screen: TTitleScreen = (load(PLAIN_SCENE) as PackedScene).instantiate() as TTitleScreen
	check(screen != null, "plain: the runtime's scene is a title screen")
	if screen == null:
		return
	TGameScreens.push(self, screen, TTitleScreen.SCREEN_ID)
	await _frames(2)
	check(screen.animations != null, "plain: it has its animation player")
	for animation: StringName in [screen.intro_animation, screen.enter_animation, screen.title_animation, screen.leave_animation, TTitleScreen.RESET_ANIMATION]:
		check(screen.animations.has_animation(animation), "plain: it has the animation %s" % animation)
	check(screen.animations.get_animation(screen.title_animation).loop_mode == Animation.LOOP_LINEAR, "plain: the title animation loops")
	check(not screen.close_on_cancel, "plain: cancel never closes the title")
	check_eq(screen.phase, TTitleScreen.Phase.INTRO, "plain: it starts with its intro")
	TGameScreens.close_all()
	await _frames(2)


func _test_boot_scene() -> void:
	ProjectSettings.set_setting(SETTING, TEST_SCENE)
	var boot: TTitleBoot = (load(BOOT_SCENE) as PackedScene).instantiate() as TTitleBoot
	check(boot != null, "boot: the boot scene is a TTitleBoot")
	if boot == null:
		return
	root.add_child(boot)
	await _frames(3)
	var top: TGameScreen = TGameScreens.top()
	check(top is TTitleScreen and top.screen_id == TTitleScreen.SCREEN_ID, "boot: it opens the title")
	TGameScreens.close_all()
	boot.queue_free()
	await _frames(2)


func _test_module_scene() -> void:
	ProjectSettings.set_setting(SETTING, null)
	check_eq(TGameScreens.scene_path(TTitleScreen.SCREEN_ID), MODULE_SCENE, "module: the module's title is the one the id opens")
	var screen: TTitleScreen = TGameScreens.open(self, TTitleScreen.SCREEN_ID) as TTitleScreen
	check(screen != null and screen.scene_file_path == MODULE_SCENE, "module: opening by id shows it")
	if screen == null:
		return
	await _frames(2)
	check_eq(screen.get_script(), load("res://addons/tessera_runtime/screens/title/t_title_screen.gd"), "module: it runs the generic title script")
	for animation: StringName in [screen.intro_animation, screen.enter_animation, screen.title_animation, screen.leave_animation, TTitleScreen.RESET_ANIMATION]:
		check(screen.animations.has_animation(animation), "module: it has the animation %s" % animation)
	check_eq(screen.phase, TTitleScreen.Phase.INTRO, "module: it starts with the intro")
	var intro: Animation = screen.animations.get_animation(screen.intro_animation)
	check(intro.length > 30.0, "module: the intro is Emerald's length (%.1f s)" % intro.length)
	check(screen.animations.get_animation(screen.title_animation).loop_mode == Animation.LOOP_LINEAR, "module: the title loops")
	check(screen.idle_seconds > 0.0, "module: the intro replays after a while, as in Emerald")
	_press(screen, TPad.A)
	check_eq(screen.phase, TTitleScreen.Phase.ENTER, "module: a press skips to the title's entrance")
	_press(screen, TPad.A)
	check_eq(screen.phase, TTitleScreen.Phase.TITLE, "module: another press skips to the waiting title")
	await _frames(3)
	_press(screen, TPad.A)
	check_eq(screen.phase, TTitleScreen.Phase.LEAVE, "module: a press leaves")
	await _wait(screen.animations.get_animation(screen.leave_animation).length + 0.2)
	var menu: TGameScreen = TGameScreens.top()
	check(menu != null and menu.screen_id == TTitleMenu.SCREEN_ID, "module: and the title menu opens")
	TGameScreens.close_all()
	await _frames(2)
