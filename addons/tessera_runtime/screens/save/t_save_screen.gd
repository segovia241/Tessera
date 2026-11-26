class_name TSaveScreen
extends TCursorScreen
## Saving the game (screen id `save`, the Save entry of the in-game menu). It shows what will be
## saved (the previews of `TSavePreviews` for the game being played), asks, warns when the slot
## holds another game, saves with `TSave.save_game`, tells the result and closes with true when
## the game was saved. The flow and the wording follow Black 2 / White 2.

enum State { ASK, OVERWRITE, SAVING, DONE, FAILED }

const SCREEN_ID: StringName = &"save"

## Where the previews of the game being played are added.
@export var previews: Container
## Shows the question, the progress and the result.
@export var message_label: Label
## Holds the answers; hidden when there is nothing to answer.
@export var choices: Control
## Answers yes.
@export var yes_button: BaseButton
## Answers no. Cancel does the same.
@export var no_button: BaseButton
## Shown only while yes is the selected answer, instead of the cursor.
@export var yes_selected_frame: CanvasItem
## Shown only while no is the selected answer, instead of the cursor.
@export var no_selected_frame: CanvasItem
## Shown only while the game is being saved.
@export var busy_mark: CanvasItem
## The slot saved to.
@export var slot: int = 0
## Seconds the saving message stays before the file is written.
@export var saving_seconds: float = 0.5
## Seconds after which the result closes by itself (B2W2: 150 frames). 0 waits for a press.
@export var done_seconds: float = 2.5
## Ask before replacing any save. When off, as in B2W2, saving again the game that was loaded or
## already saved does not ask; only a new game started over another save does.
@export var always_ask_overwrite: bool = false
## The question (a translation key).
@export var ask_key: String = "SAVE_ASK"
## The warning before replacing another game's save.
@export var overwrite_key: String = "SAVE_OVERWRITE"
## Shown while saving.
@export var saving_key: String = "SAVE_SAVING"
## Shown when the game was saved; `{player}` is the player's name.
@export var done_key: String = "SAVE_DONE"
## Shown when the game could not be saved.
@export var failed_key: String = "SAVE_FAILED"
## The name used in the messages when the player has none.
@export var unnamed_key: String = "SAVE_PREVIEW_UNNAMED"

var state: State = State.ASK
var map: TesseraMap = null
var last_error: Error = OK
var preview_nodes: Array[Node] = []

var _elapsed: float = 0.0
var _shown_key: String = ""


func _opened() -> void:
	TGameBoot.ensure()
	if yes_button != null:
		yes_button.pressed.connect(answer.bind(true))
	if no_button != null:
		no_button.pressed.connect(answer.bind(false))
	map = args.get("map") as TesseraMap
	if map == null:
		map = find_map(get_tree())
	TSave.state().capture_preview(map)
	if previews != null:
		for node: Node in TSavePreviews.build(current_info()):
			previews.add_child(node)
			preview_nodes.append(node)
	_enter(State.ASK)


## What the game being played would show as a save: the summaries of the registered sections, in
## the shape of `TSave.slot_info()`.
static func current_info() -> Dictionary:
	var summaries: Dictionary = {}
	for section_id: StringName in TSave.section_ids():
		summaries[section_id] = TSave.get_section(section_id).summary()
	return {TSave.KEY_SAVED_AT: int(Time.get_unix_time_from_system()), TSave.KEY_SECTIONS: summaries}


## The map of the current scene, null when the game is not on a map.
static func find_map(tree: SceneTree) -> TesseraMap:
	var scene: Node = tree.current_scene if tree != null else null
	if scene == null:
		return null
	if scene is TesseraMap:
		return scene as TesseraMap
	var found: Array[Node] = scene.find_children("*", "TesseraMap", true, false)
	return found[0] as TesseraMap if not found.is_empty() else null


## Whether saving now replaces the save of another game.
func replaces_another_game() -> bool:
	if not TSave.has_save(slot):
		return false
	return always_ask_overwrite or not TSave.state().from_save


## Yes or no to the question on screen.
func answer(yes: bool) -> void:
	if state == State.ASK:
		if not yes:
			close(false)
		elif replaces_another_game():
			_enter(State.OVERWRITE)
		else:
			_enter(State.SAVING)
	elif state == State.OVERWRITE:
		if yes:
			_enter(State.SAVING)
		else:
			close(false)


## Closes the result.
func finish() -> void:
	if state == State.DONE:
		close(true)
	elif state == State.FAILED:
		close(false)


func _enter(next: State) -> void:
	state = next
	_elapsed = 0.0
	var asking: bool = next == State.ASK or next == State.OVERWRITE
	if choices != null:
		choices.visible = asking
	if busy_mark != null:
		busy_mark.visible = next == State.SAVING
	var list: Array[Control] = []
	if asking:
		if yes_button != null:
			list.append(yes_button)
		if no_button != null:
			list.append(no_button)
	if yes_selected_frame != null:
		yes_selected_frame.visible = false
	if no_selected_frame != null:
		no_selected_frame.visible = false
	set_items(list, list.size() - 1 if next == State.OVERWRITE else 0)
	match next:
		State.ASK:
			_show(ask_key)
		State.OVERWRITE:
			_show(overwrite_key)
		State.SAVING:
			_show(saving_key)
		State.DONE:
			_show(done_key)
		State.FAILED:
			_show(failed_key)


func _save() -> void:
	last_error = TSave.save_game(map, slot) if map != null else TSave.save_slot(slot)
	if last_error == OK:
		TSave.state().from_save = true
		_enter(State.DONE)
	else:
		_enter(State.FAILED)


func _show(key: String) -> void:
	_shown_key = key
	if message_label == null:
		return
	var player_name: String = TSave.state().player_name
	if player_name.is_empty():
		player_name = tr(unnamed_key)
	message_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	message_label.text = tr(key).format({"player": player_name})


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and not _shown_key.is_empty():
		_show(_shown_key)


func _process(delta: float) -> void:
	super._process(delta)
	if is_closing:
		return
	_elapsed += delta
	if state == State.SAVING and _elapsed >= saving_seconds:
		_save()
	elif state == State.DONE and done_seconds > 0.0 and _elapsed >= done_seconds:
		finish()


func _action(action_name: StringName) -> bool:
	match state:
		State.SAVING:
			return true
		State.DONE, State.FAILED:
			if action_name == &"interact" or action_name == &"cancel":
				finish()
			return true
	if action_name == &"cancel":
		answer(false)
		return true
	return super._action(action_name)


func _input(event: InputEvent) -> void:
	if is_closing or not is_top():
		return
	if state == State.DONE or state == State.FAILED:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			finish()
		return
	super._input(event)


func _item_selected(item: Control, on: bool) -> void:
	if item == yes_button and yes_selected_frame != null:
		yes_selected_frame.visible = on
	elif item == no_button and no_selected_frame != null:
		no_selected_frame.visible = on


func _shows_cursor(item: Control) -> bool:
	if item == yes_button:
		return yes_selected_frame == null
	if item == no_button:
		return no_selected_frame == null
	return true
