class_name TGenderSelectScreen
extends TGameScreen
## The "are you a boy or a girl?" choice (screen id `gender_select`): the choices side by side,
## left and right bring one to the front, interact chooses it, and a yes / no question confirms
## it or goes back to the choice. The choices are data (`TGenderOption`). `args`: `prompt`,
## `confirm`, `options`, `selected`, `allow_cancel`. The result is the id of the choice made, or
## null when it was cancelled.

const SCREEN_ID: StringName = &"gender_select"

enum State { OPENING, PRESENTING, CHOOSING, DECIDING, CONFIRMING, RETURNING, DONE }

@export_group("Choices")
## The choices offered, in order. `args.options` replaces them.
@export var options: Array[TGenderOption] = []
## The options placed in the scene, one per choice in order.
@export var option_nodes: Array[TGenderSelectOption] = []
## Where an option is added for each choice beyond the ones placed in the scene.
@export var option_holder: Container
## The option added for those choices; its root is a `TGenderSelectOption`.
@export var option_scene: PackedScene
## Moving past the last choice goes to the first one.
@warning_ignore("shadowed_global_identifier")
@export var wrap: bool = false
## A click or tap on a choice that is not in front chooses it at once.
@export var tap_chooses_at_once: bool = false

@export_group("Texts")
## Shows the question.
@export var prompt_label: Label
## The question when `args.prompt` is not given.
@export var default_prompt: String = "GENDER_SELECT_PROMPT"
## Asks to confirm the choice unless `args.confirm` says otherwise.
@export var ask_confirm: bool = true
## The yes / no question; shown only while it is asked.
@export var confirm_box: Control
## Shows the question of the choice made.
@export var confirm_label: Label
## The question of a choice without its own; `{choice}` is the name of the choice.
@export var default_confirm: String = "GENDER_SELECT_CONFIRM"
@export var yes_button: BaseButton
@export var no_button: BaseButton
## Placed over the selected answer. Keep it outside containers.
@export var confirm_cursor: Control

@export_group("Sounds")
## Plays the sounds below.
@export var sound_player: AudioStreamPlayer
@export var sound_open: AudioStream
@export var sound_move: AudioStream
@export var sound_decide: AudioStream
@export var sound_back: AudioStream

var state: State = State.OPENING
var offered: Array[TGenderOption] = []
var shown: Array[TGenderSelectOption] = []
var front: int = 0
var answer_yes: bool = true

var _first: int = 0
var _confirm: bool = true
var _allow_cancel: bool = false


func front_option() -> TGenderOption:
	return offered[front] if front >= 0 and front < offered.size() else null


func _opened() -> void:
	TGameBoot.ensure()
	close_on_cancel = false
	TAudio.ensure_buses()
	if sound_player != null:
		sound_player.bus = TAudio.UI
	_confirm = bool(args.get("confirm", ask_confirm))
	_allow_cancel = bool(args.get("allow_cancel", false))
	if prompt_label != null:
		prompt_label.text = str(args.get("prompt", default_prompt))
	if confirm_box != null:
		confirm_box.visible = false
	if confirm_cursor != null:
		confirm_cursor.visible = false
	if yes_button != null:
		yes_button.pressed.connect(answer.bind(true))
	if no_button != null:
		no_button.pressed.connect(answer.bind(false))
	_bind_options()
	var wanted: StringName = StringName(str(args.get("selected", "")))
	for index: int in offered.size():
		if offered[index].id == wanted:
			_first = index
	front = _first
	state = State.OPENING
	_play(sound_open)
	for node: TGenderSelectOption in shown:
		node.play_open()


func _closing() -> void:
	if sound_player != null and sound_player.playing:
		sound_player.reparent(get_tree().root)
		sound_player.finished.connect(sound_player.queue_free)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and state == State.CONFIRMING:
		_refresh_question()


func _bind_options() -> void:
	offered.clear()
	shown.clear()
	var given: Array = args.get("options", []) as Array
	for entry: Variant in given:
		var option: TGenderOption = entry as TGenderOption if entry is TGenderOption else null
		if option != null:
			offered.append(option)
	if offered.is_empty():
		for option: TGenderOption in options:
			if option != null:
				offered.append(option)
	for index: int in maxi(offered.size(), option_nodes.size()):
		var node: TGenderSelectOption = option_nodes[index] if index < option_nodes.size() else null
		if index >= offered.size():
			if node != null:
				node.visible = false
			continue
		if node == null and option_scene != null and option_holder != null:
			node = option_scene.instantiate() as TGenderSelectOption
			if node != null:
				option_holder.add_child(node)
		if node == null:
			offered.resize(index)
			return
		node.setup(offered[index])
		node.pressed.connect(_on_option_pressed.bind(node))
		shown.append(node)


## Brings a choice to the front.
func show_front(index: int) -> bool:
	if state != State.CHOOSING or index == front or index < 0 or index >= shown.size():
		return false
	front = index
	_play(sound_move)
	_pose_front()
	state = State.PRESENTING
	return true


## Chooses the choice in front: asks to confirm it, or closes with it.
func choose() -> bool:
	if state != State.CHOOSING or front_option() == null:
		return false
	_play(sound_decide)
	for index: int in shown.size():
		shown[index].set_pose(TGenderSelectOption.Pose.CHOSEN if index == front else TGenderSelectOption.Pose.DISMISSED)
	state = State.DECIDING
	return true


## Answers the yes / no question: yes closes with the choice, no goes back to choosing.
func answer(yes: bool) -> void:
	if state != State.CONFIRMING:
		return
	if confirm_box != null:
		confirm_box.visible = false
	if confirm_cursor != null:
		confirm_cursor.visible = false
	if yes:
		_play(sound_decide)
		_finish()
		return
	_play(sound_back)
	for node: TGenderSelectOption in shown:
		node.set_pose(TGenderSelectOption.Pose.IDLE)
	front = _first
	state = State.RETURNING


func _finish() -> void:
	state = State.DONE
	close(front_option().id)


func _pose_front() -> void:
	for index: int in shown.size():
		shown[index].set_pose(TGenderSelectOption.Pose.FRONT if index == front else TGenderSelectOption.Pose.BACK)


func _settled() -> bool:
	for node: TGenderSelectOption in shown:
		if not node.is_settled():
			return false
	return true


func _process(_delta: float) -> void:
	_place_confirm_cursor()
	if is_closing or not _settled():
		return
	match state:
		State.OPENING, State.RETURNING:
			_pose_front()
			state = State.PRESENTING
		State.PRESENTING:
			state = State.CHOOSING
		State.DECIDING:
			if _confirm and confirm_box != null:
				answer_yes = true
				_refresh_question()
				confirm_box.visible = true
				state = State.CONFIRMING
			else:
				_finish()


func _refresh_question() -> void:
	var option: TGenderOption = front_option()
	if confirm_label == null or option == null:
		return
	if not option.confirm_key.is_empty():
		confirm_label.text = tr(option.confirm_key)
	else:
		confirm_label.text = tr(default_confirm).format({"choice": tr(option.title_key)})


func _place_confirm_cursor() -> void:
	if confirm_cursor == null:
		return
	var target: BaseButton = yes_button if answer_yes else no_button
	confirm_cursor.visible = state == State.CONFIRMING and target != null
	if confirm_cursor.visible:
		var rect: Rect2 = target.get_global_rect()
		confirm_cursor.global_position = rect.position
		confirm_cursor.size = rect.size


func _action(action_name: StringName) -> bool:
	match state:
		State.CHOOSING:
			match action_name:
				&"move_left":
					_step(-1)
				&"move_right":
					_step(1)
				&"interact":
					choose()
				&"cancel":
					if _allow_cancel:
						_play(sound_back)
						state = State.DONE
						close(null)
		State.CONFIRMING:
			match action_name:
				&"move_up", &"move_down", &"move_left", &"move_right":
					answer_yes = not answer_yes
					_play(sound_move)
				&"interact":
					answer(answer_yes)
				&"cancel":
					answer(false)
	return true


func _step(direction: int) -> void:
	var target: int = front + direction
	if wrap:
		target = posmod(target, maxi(1, shown.size()))
	show_front(target)


func _on_option_pressed(node: TGenderSelectOption) -> void:
	var index: int = shown.find(node)
	if state != State.CHOOSING or index < 0:
		return
	if index == front:
		choose()
	elif show_front(index) and tap_chooses_at_once:
		state = State.CHOOSING
		choose()


func _play(stream: AudioStream) -> void:
	if stream == null or sound_player == null or not sound_player.is_inside_tree():
		return
	sound_player.stream = stream
	sound_player.play()
