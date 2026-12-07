class_name TTitleMenuScreen
extends TCursorScreen
## The menu after the title (screen id `title_menu`): a row per entry of `TTitleMenu`, and what
## the save holds, built by `TSavePreviews`, next to Continue. Cancel goes back to the title.
## Starting a new game while a save exists asks first, in `warning`. A row or a button of the warning
## touched or clicked sounds as A does (`choose_sound`); the warning has its own sounds for opening
## and for going back. The screen's `music` stops when Continue or New Game leaves for a map (a map
## without music would keep it); a New Game that opens a screen first (the rules) keeps it playing.

## Where the rows are added.
@export var rows: Container
## The row of an entry; its root is a `TTitleMenuRow`.
@export var row_scene: PackedScene
## The row of Continue, when it differs (one that holds the previews). Optional.
@export var continue_row_scene: PackedScene
## Where the save's previews go when the row of Continue has no place for them. Optional.
@export var previews: Container
## Hidden when there is no save to preview (the panel around `previews`).
@export var preview_panel: CanvasItem
## This menu's own scene for a registered preview id (`TSavePreviews`), instead of the registered one:
## a game's title menu with its own look for the save. An id not registered is not shown.
@export var preview_scenes: Dictionary[StringName, PackedScene] = {}
## Shows why Continue or New Game could not start.
@export var message_label: Label
## Shown to confirm a new game while a save exists.
@export var warning: Control
## Starts the new game from the warning.
@export var warning_confirm_button: BaseButton
## Leaves the warning.
@export var warning_back_button: BaseButton
## Shown only while the confirm button of the warning is the selected item.
@export var warning_confirm_frame: CanvasItem
## Shown only while the back button of the warning is the selected item.
@export var warning_back_frame: CanvasItem
@export_group("Sounds")
## Played when the warning opens and when it is left without starting (its back button, B).
@export var warning_open_sound: AudioStream
@export var warning_back_sound: AudioStream
@export_group("")

var menu_rows: Array[TTitleMenuRow] = []
var preview_nodes: Array[Node] = []
var warning_open: bool = false


func _opened() -> void:
	TGameBoot.begin()
	if warning_confirm_button != null:
		warning_confirm_button.pressed.connect(confirm_new_game)
	if warning_back_button != null:
		warning_back_button.pressed.connect(_on_warning_back)
	if warning != null:
		warning.visible = false
	rebuild()


func _resumed(_child: TGameScreen, _child_result: Variant) -> void:
	rebuild(selected)


## Builds the rows again from the registered entries.
func rebuild(select_index: int = 0) -> void:
	menu_rows.clear()
	preview_nodes.clear()
	warning_open = false
	if message_label != null:
		message_label.text = ""
	var list: Array[Control] = []
	var holder: Container = previews
	_clear(previews)
	if rows != null:
		_clear(rows)
		for item: TTitleMenu.Entry in TTitleMenu.entries():
			var packed: PackedScene = continue_row_scene if item.id == TTitleMenu.CONTINUE and continue_row_scene != null else row_scene
			var row: TTitleMenuRow = packed.instantiate() as TTitleMenuRow if packed != null else null
			if row == null:
				continue
			rows.add_child(row)
			row.setup(item)
			row.pressed.connect(_on_row_pressed.bind(row))
			if item.id == TTitleMenu.CONTINUE and row.previews != null:
				holder = row.previews
			menu_rows.append(row)
			list.append(row)
	var info: Dictionary = TSave.slot_info(TTitleMenu.SLOT) if TTitleMenu.has_save() else {}
	if holder != null and not info.is_empty():
		for node: Node in TSavePreviews.build(info, preview_scenes):
			holder.add_child(node)
			preview_nodes.append(node)
	if preview_panel != null:
		preview_panel.visible = not info.is_empty()
	set_items(list, select_index)


func row_of(id: StringName) -> TTitleMenuRow:
	for row: TTitleMenuRow in menu_rows:
		if row.entry != null and row.entry.id == id:
			return row
	return null


## Runs an entry: its action, or its screen.
func run(item: TTitleMenu.Entry) -> void:
	if item == null or warning_open:
		return
	if message_label != null:
		message_label.text = ""
	if item.action.is_valid():
		item.action.call(self)
	elif item.screen_id != &"":
		if open(item.screen_id) == null:
			fail("TITLE_MENU_NO_SCREEN")


## Shows a line explaining what went wrong (a translation key).
func fail(text_key: String) -> void:
	if message_label != null:
		message_label.text = text_key


## Opens the warning before a new game. False when the scene has none.
func ask_new_game() -> bool:
	if warning == null or warning_confirm_button == null:
		return false
	warning_open = true
	warning.visible = true
	TAudio.play_ui(warning_open_sound)
	var list: Array[Control] = [warning_confirm_button]
	if warning_back_button != null:
		list.append(warning_back_button)
	set_items(list, list.size() - 1)
	return true


func confirm_new_game() -> void:
	if not warning_open:
		return
	close_warning()
	TTitleMenu.new_game(self)


func close_warning() -> void:
	if not warning_open:
		return
	warning_open = false
	if warning != null:
		warning.visible = false
	if warning_confirm_frame != null:
		warning_confirm_frame.visible = false
	if warning_back_frame != null:
		warning_back_frame.visible = false
	var list: Array[Control] = []
	list.assign(menu_rows)
	set_items(list, maxi(0, menu_rows.find(row_of(TTitleMenu.NEW_GAME))))


func _action(action_name: StringName) -> bool:
	if warning_open and action_name == &"cancel":
		TAudio.play_ui(warning_back_sound)
		close_warning()
		return true
	return super._action(action_name)


func _item_selected(item: Control, on: bool) -> void:
	var row: TTitleMenuRow = item as TTitleMenuRow
	if row != null:
		row.set_selected(on)
	elif item == warning_confirm_button and warning_confirm_frame != null:
		warning_confirm_frame.visible = on
	elif item == warning_back_button and warning_back_frame != null:
		warning_back_frame.visible = on


func _shows_cursor(item: Control) -> bool:
	var row: TTitleMenuRow = item as TTitleMenuRow
	if row != null:
		return row.selected_frame == null
	if item == warning_confirm_button:
		return warning_confirm_frame == null
	if item == warning_back_button:
		return warning_back_frame == null
	return true


func _item_activate(item: Control) -> void:
	var row: TTitleMenuRow = item as TTitleMenuRow
	if row != null:
		run(row.entry)
		return
	super._item_activate(item)


func _on_row_pressed(row: TTitleMenuRow) -> void:
	if warning_open or is_closing or not is_top():
		return
	select_item(row, false)
	TAudio.play_ui(choose_sound)
	run(row.entry)


## The back button of the warning, pressed by touch or by A: its sound is played after the press's own
## (`choose_sound`), so going back always sounds as going back.
func _on_warning_back() -> void:
	if warning_open:
		_play_back_sound.call_deferred()
	close_warning()


func _play_back_sound() -> void:
	TAudio.play_ui(warning_back_sound)


## Stops the screen's `music` when it is still the one playing (the game is leaving for a map).
func stop_music() -> void:
	if music != null and TMapMusic.current() == music:
		TMapMusic.stop()


func _clear(holder: Node) -> void:
	if holder == null:
		return
	for child: Node in holder.get_children():
		holder.remove_child(child)
		child.queue_free()
