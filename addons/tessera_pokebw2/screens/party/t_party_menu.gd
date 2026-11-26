class_name TPartyMenu
extends Control
## The menu of the party screen, as in B2W2: a column of entries at the bottom right, the active
## one lit and pulsing. `open_menu` adds one `button_scene` per entry to `list`; `chosen(id)` is
## emitted by the pad (through `handle_action`) or by a click, `cancelled` by cancel.

signal chosen(id: StringName)
signal cancelled

## One entry (a `TPartyMenuButton`).
@export var button_scene: PackedScene
## Where the entries are added, top to bottom.
@export var list: Container
## Ticks of one pulse of the active entry.
@export var pulse_ticks: int = 64

var entries: Array[Dictionary] = []
var cursor: int = 0
var buttons: Array[TPartyMenuButton] = []

var _tick: int = 0


func _ready() -> void:
	visible = false
	set_physics_process(false)


## Opens with `items`, each `{"id": StringName, "text": translation key}`.
func open_menu(items: Array[Dictionary], start: int = 0) -> void:
	close_menu()
	entries = items
	if button_scene != null and list != null:
		for i: int in items.size():
			var button: TPartyMenuButton = button_scene.instantiate() as TPartyMenuButton
			if button == null:
				break
			list.add_child(button)
			button.setup(StringName(str(items[i].get("id", ""))), str(items[i].get("text", "")))
			button.pressed.connect(_on_button_pressed.bind(i))
			buttons.append(button)
	cursor = clampi(start, 0, maxi(0, entries.size() - 1))
	_tick = 0
	visible = true
	set_physics_process(true)
	_paint()


func close_menu() -> void:
	for button: TPartyMenuButton in buttons:
		if button.get_parent() != null:
			button.get_parent().remove_child(button)
		button.queue_free()
	buttons.clear()
	entries = []
	visible = false
	set_physics_process(false)


func is_open() -> bool:
	return visible


func entry_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for entry: Dictionary in entries:
		ids.append(StringName(str(entry.get("id", ""))))
	return ids


## A game action while the menu is open. True when it used it.
func handle_action(action: StringName) -> bool:
	if not visible or entries.is_empty():
		return false
	match action:
		&"move_up":
			cursor = posmod(cursor - 1, entries.size())
			_paint()
		&"move_down":
			cursor = posmod(cursor + 1, entries.size())
			_paint()
		&"interact":
			choose(cursor)
		&"cancel":
			cancelled.emit()
		_:
			return false
	return true


func choose(index: int) -> void:
	if index < 0 or index >= entries.size():
		return
	cursor = index
	_paint()
	chosen.emit(StringName(str(entries[index].get("id", ""))))


func _on_button_pressed(index: int) -> void:
	if visible:
		choose(index)


func _paint() -> void:
	for i: int in buttons.size():
		buttons[i].set_active(i == cursor)


func _physics_process(_delta: float) -> void:
	_tick = (_tick + 1) % maxi(1, pulse_ticks)
	if cursor < buttons.size():
		buttons[cursor].set_pulse((cos(TAU * float(_tick) / float(maxi(1, pulse_ticks))) + 1.0) / 2.0)
