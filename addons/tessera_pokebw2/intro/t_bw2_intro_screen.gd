class_name TBw2IntroScreen
extends TGameScreen
## Professor Juniper's introduction after New Game (B2W2's `intro_script.c`, texts of
## `game_start`), on the DS top screen (256x192) scaled to the screen's height: from black, "Hi
## there! Welcome to the world of Pokémon!" and "My name is Professor Juniper..."; she steps aside,
## throws a Poké Ball (her MCSS's throw) and Cinccino comes out in a flash of white with its cry; she
## talks about Pokémon, fades, and asks "Are you a boy? Or a girl?" (the gender screen; the answer is
## the save's variable `player_gender`, 0 boy and 1 girl), then the name (the name input; "Your name
## is X?"), "So your name's X! What a wonderful name!", her farewell, and the game starts at
## `start_map` (the player at `start_warp`).
##
## The scene sets the art (`professor`, `pokemon`, `background`) and where things stand on the stage;
## the texts are translation keys.

## Hides the on-screen pad while this screen shows: the professor's talk is moved on by touching its messages and choices.
const HIDES_PAD: StringName = &"intro"

const SCREEN_ID: StringName = &"bw2_intro"
const STAGE: Vector2 = Vector2(256.0, 192.0)
const GENDER_VAR: StringName = &"player_gender"
const GENDER_SCREEN: StringName = &"gender_select"
const NAME_SCREEN: StringName = &"name_input"
## Where she stands, where she steps to for the Pokémon, and where it appears (stage pixels; the
## script's MCSS units are 8 pixels).
const PROFESSOR_AT: Vector2 = Vector2(128.0, 104.0)
const PROFESSOR_ASIDE: float = 64.0
const PROFESSOR_STEP: float = 1.6
const POKEMON_AT: Vector2 = Vector2(88.0, 110.0)
const FADE_STEP_FRAMES: int = 2
const FADE_STEPS: int = 16

@export var background: Texture2D
@export var professor: TBw2McssSprite
@export var pokemon: Texture2D
@export var pokemon_species: String = "Cinccino"
## The map New Game ends on (the player where that map places it).
@export_file("*.tscn") var start_map: String = "res://maps/inside_of_truck.tscn"
## The map New Game ends on when `start_map` is not in the game (a game whose first map is made
## later); empty for none.
@export_file("*.tscn") var fallback_map: String = ""
## The introduction's music (B2W2's `SEQ_BGM_STARTING2` in the template), faded out at the end.
@export_file("*.ogg") var music_path: String = "res://assets/audio/music/starting2.ogg"
## Rosa's sheets for a girl: each of the player's sheets with `boy_sheet` in its file name gets
## `girl_sheet` instead (`TBw2PlayerLook`).
@export var boy_sheet: String = "nate"
@export var girl_sheet: String = "rosa"

var _black: float = 1.0
var _white: float = 0.0
var _pokemon_alpha: float = 0.0
var _professor_x: float = 0.0
var _professor_alpha: float = 1.0
var _overlay: ColorRect = null
var _flash: ColorRect = null


func _opened() -> void:
	close_on_cancel = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	if professor != null:
		professor.play(0)
	_flash = ColorRect.new()
	_overlay = ColorRect.new()
	for cover: ColorRect in [_flash, _overlay]:
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(cover)
	_layout()
	resized.connect(_layout)
	run.call_deferred()


func _layout() -> void:
	if professor != null:
		var zoom: float = size.y / STAGE.y
		professor.scale = Vector2(zoom, zoom)
		professor.position = _on_screen(PROFESSOR_AT + Vector2(_professor_x, 0.0))
		professor.modulate.a = _professor_alpha
	if _flash != null:
		_flash.color = Color(1, 1, 1, _white)
		_overlay.color = Color(0, 0, 0, _black)
	queue_redraw()


func _on_screen(stage_point: Vector2) -> Vector2:
	var zoom: float = size.y / STAGE.y
	return Vector2((size.x - STAGE.x * zoom) / 2.0, 0.0) + stage_point * zoom


func run() -> void:
	var tree: SceneTree = get_tree()
	await _frames(1)
	if ResourceLoader.exists(music_path):
		var stream: AudioStream = load(music_path) as AudioStream
		if stream != null:
			TMapMusic.play(tree, stream)
	await _fade(&"_black", 1.0, 0.0, FADE_STEP_FRAMES)
	await _frames(90)
	await _talk(&"BW2_INTRO_HI_THERE")
	await _talk(&"BW2_INTRO_I_AM_JUNIPER")
	await _show_pokemon()
	await _talk(&"BW2_INTRO_POKEMON_WORLD")
	await _talk(&"BW2_INTRO_POKEMON_POWERS")
	await _fade(&"_pokemon_alpha", 1.0, 0.0, 1)
	await _move_professor(0.0)
	professor.play(1)
	await _talk(&"BW2_INTRO_ABOUT_YOU")
	await _fade(&"_professor_alpha", 1.0, 0.0, 1)
	var girl: bool = await _ask_gender()
	TSave.state().set_var(GENDER_VAR, 1 if girl else 0)
	await _fade(&"_professor_alpha", 0.0, 1.0, 1)
	await _ask_name()
	await _talk(&"BW2_INTRO_WONDERFUL_NAME")
	await _talk(&"BW2_INTRO_ENTRUST")
	await _talk(&"BW2_INTRO_JOURNEY")
	await _fade(&"_professor_alpha", 1.0, 0.0, 1)
	await _fade(&"_black", 0.0, 1.0, 6)
	TMapMusic.stop()
	start_game(tree)


## Leaves the intro for the first map.
func start_game(tree: SceneTree) -> void:
	TGameScreens.close_all()
	var first_map: String = start_map_path()
	if not first_map.is_empty():
		tree.change_scene_to_file(first_map)


## The map New Game goes to: `start_map`, else `fallback_map`, else "" when neither is in the game.
func start_map_path() -> String:
	for path: String in [start_map, fallback_map]:
		if not path.is_empty() and ResourceLoader.exists(path):
			return path
	return ""


func _talk(key: StringName) -> void:
	await TMessage.show(get_tree(), tr(key).format({"player": TSave.state().player_name}))


## Her step aside, the throw, Cinccino in a white flash and its cry (`INTRO_SCRIPT_POKEMON`).
func _show_pokemon() -> void:
	await _move_professor(PROFESSOR_ASIDE)
	professor.play(2, false)
	await _frames(52)
	await _frames(60)
	await _frames(26)
	professor.play(1)
	_pokemon_alpha = 1.0
	_white = 1.0
	queue_redraw()
	TBw2Cries.play(pokemon_species)
	await _fade(&"_white", 1.0, 0.0, 6)


func _move_professor(to: float) -> void:
	while not is_equal_approx(_professor_x, to):
		_professor_x = move_toward(_professor_x, to, PROFESSOR_STEP)
		_layout()
		await get_tree().process_frame


## The gender screen; a girl is true. "You're a boy, right?" is the screen's confirmation.
func _ask_gender() -> bool:
	if not TGameScreens.has(GENDER_SCREEN):
		return false
	while true:
		var screen: TGameScreen = TGameScreens.open(get_tree(), GENDER_SCREEN, {"prompt": tr(&"BW2_INTRO_BOY_OR_GIRL"), "allow_cancel": false})
		if screen == null:
			return false
		var picked: Variant = await screen.closed
		if picked != null:
			return str(picked) == "girl"
	return false


## The name input until the player agrees with "Your name is X?".
func _ask_name() -> void:
	await _talk(&"BW2_INTRO_YOUR_NAME")
	while true:
		await _fade(&"_black", 0.0, 1.0, FADE_STEP_FRAMES)
		if TGameScreens.has(NAME_SCREEN):
			var sheet: String = "res://assets/bw2/characters/%s.png" % (girl_sheet if TSave.state().get_var(GENDER_VAR) == 1 else boy_sheet)
			var screen: TGameScreen = TNameInput.ask_player_name(get_tree(), TSave.state().player_name, (sheet as Variant) if ResourceLoader.exists(sheet) else (true as Variant))
			if screen != null:
				var written: Variant = await screen.closed
				if written is String and not str(written).strip_edges().is_empty():
					TSave.state().player_name = str(written).strip_edges()
					TMessage.player_name = TSave.state().player_name
		if TSave.state().player_name.is_empty():
			TSave.state().player_name = tr(&"BW2_INTRO_DEFAULT_GIRL" if TSave.state().get_var(GENDER_VAR) == 1 else &"BW2_INTRO_DEFAULT_BOY")
			TMessage.player_name = TSave.state().player_name
		await _fade(&"_black", 1.0, 0.0, FADE_STEP_FRAMES)
		if await TMessage.ask(get_tree(), tr(&"BW2_INTRO_NAME_RIGHT").format({"player": TSave.state().player_name})):
			return


func _fade(field: StringName, from: float, to: float, step_frames: int) -> void:
	set(field, from)
	_layout()
	for step: int in FADE_STEPS:
		await _frames(maxi(1, step_frames))
		set(field, lerpf(from, to, float(step + 1) / FADE_STEPS))
		_layout()


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if background != null:
		var zoom: float = size.y / STAGE.y
		var shown: Vector2 = Vector2(maxf(size.x, STAGE.x * zoom), size.y)
		draw_texture_rect(background, Rect2((size - shown) / 2.0, shown), false)
	if pokemon != null and _pokemon_alpha > 0.0:
		var zoom2: float = size.y / STAGE.y
		var side: Vector2 = Vector2(pokemon.get_size()) * zoom2 * 0.5
		draw_texture_rect(pokemon, Rect2(_on_screen(POKEMON_AT) - side / 2.0, side), false, Color(1, 1, 1, _pokemon_alpha))


func _action(_action_name: StringName) -> bool:
	return true


func _enter_tree() -> void:
	TTouchControls.hide_for(get_tree(), HIDES_PAD)


func _exit_tree() -> void:
	TTouchControls.show_for(get_tree(), HIDES_PAD)
