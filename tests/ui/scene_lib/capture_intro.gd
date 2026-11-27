extends SceneTree
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_intro.gd -- <output folder>

var _out: String = ""
var _taken: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	TGameBoot.ensure()
	TSave.new_game()
	var holder: Control = Control.new()
	root.add_child(holder)
	var intro: TBw2IntroScreen = TGameScreens.open(self, TBw2IntroScreen.SCREEN_ID) as TBw2IntroScreen
	intro.start_map = ""
	var texts: int = 0
	for i: int in 9000:
		await process_frame
		var top: TGameScreen = TGameScreens.top()
		if top == null:
			break
		if intro._pokemon_alpha >= 1.0 and intro._white < 0.3:
			_shot("3_pokemon")
		if intro.professor.animation == 2 and intro.professor.frame == 40:
			_shot("2_throw")
		if top.screen_id == &"gender_select":
			for j: int in 90:
				await process_frame
			_shot("5_gender")
			top.close("girl")
			continue
		if top.screen_id == &"name_input":
			for j: int in 40:
				await process_frame
			_shot("6_name")
			top.close("Rosa")
			continue
		if TMessage.is_open() and i % 50 == 0:
			texts += 1
			if texts == 1:
				_shot("1_hello")
			if texts == 12:
				_shot("4_about")
			if TMessage.box() != null and not TMessage.box()._choices.is_empty():
				_shot("7_name_right")
			_press()
	_shot("8_end")
	print("INTRO gender=", TSave.state().get_var(&"player_gender"), " name=", TSave.state().player_name)
	quit()


func _shot(shot_name: String) -> void:
	if _taken.has(shot_name):
		return
	_taken[shot_name] = true
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))


func _press() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(TPad.A)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(TPad.A)
	release.pressed = false
	Input.parse_input_event(release)
