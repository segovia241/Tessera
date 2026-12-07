class_name TBw2ZonesScreen
extends TGameScreen
## The capture zones of the run (`TBw2CaptureZones`) and their state: not visited, pending, caught
## (with the Pokémon) or failed (the first encounter defeated, fled or lost). Screen id
## `capture_zones`; the pause menu lists it while the Nuzlocke is on. One row (`row_scene`) per zone,
## `visible_rows` at a time; up and down scroll, cancel or `back_button` (touch) closes. By touch a
## finger dragged on the rows scrolls them (a row for every `drag_step` pixels, the list following
## the finger) and the mouse wheel scrolls too. The design is the scene's; the script fills the nodes
## it is given and skips the ones left empty.

## Where the rows go; what it holds in the scene (sample rows) is removed when the screen opens.
@export var rows: Container
@export var row_scene: PackedScene
@export var visible_rows: int = 7
## "{caught} caught, {failed} failed of {total}".
@export var count_label: Label
@export var count_key: String = "BW2_ZONES_COUNT"
## Shown while there are rows above or below the ones in view.
@export var more_above: CanvasItem
@export var more_below: CanvasItem
## Closes the screen when pressed: the way back on a touch screen, where the pad is hidden.
@export var back_button: BaseButton
## Pixels a finger drags on the rows to scroll one row; 0 takes a row's height.
@export var drag_step: float = 0.0
@export_group("Sounds")
## Played when the list scrolls (the pad, a drag or the wheel); closing plays `close_sound`.
@export var move_sound: AudioStream
@export_group("")

var zones: PackedStringArray = PackedStringArray()
var first: int = 0
var row_nodes: Array[TBw2ZoneRow] = []
var _dragging: bool = false
var _drag_rest: float = 0.0


func _opened() -> void:
	if back_button != null and not back_button.pressed.is_connected(close):
		back_button.pressed.connect(close)
	zones = TBw2CaptureZones.ids()
	_build_rows()
	show_from(0)


func _action(action_name: StringName) -> bool:
	match action_name:
		&"move_up":
			scroll(-1)
			return true
		&"move_down":
			scroll(1)
			return true
	return super._action(action_name)


func _build_rows() -> void:
	row_nodes.clear()
	if rows == null:
		return
	for child: Node in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if row_scene == null:
		return
	for i: int in mini(visible_rows, zones.size()):
		var row: TBw2ZoneRow = row_scene.instantiate() as TBw2ZoneRow
		if row != null:
			rows.add_child(row)
			row_nodes.append(row)


## Shows the zones from `index` on.
func show_from(index: int) -> void:
	first = clampi(index, 0, maxi(0, zones.size() - row_nodes.size()))
	var section: TBw2ChallengeSection = TBw2ChallengeSection.shared()
	for i: int in row_nodes.size():
		var zone: String = zones[first + i]
		var state: StringName = TBw2CaptureZones.status(zone)
		var species: String = ""
		if state == TBw2CaptureZones.STATUS_CAUGHT or state == TBw2CaptureZones.STATUS_FAILED:
			species = str((section.areas.get(zone, {}) as Dictionary).get("species", ""))
		row_nodes[i].show_zone(TBw2CaptureZones.name_of(zone), state, species)
	if more_above != null:
		more_above.visible = first > 0
	if more_below != null:
		more_below.visible = first + row_nodes.size() < zones.size()
	if count_label != null:
		var caught: int = 0
		var failed: int = 0
		for zone: String in zones:
			var state: StringName = TBw2CaptureZones.status(zone)
			caught += 1 if state == TBw2CaptureZones.STATUS_CAUGHT else 0
			failed += 1 if state == TBw2CaptureZones.STATUS_FAILED else 0
		count_label.text = tr(count_key).format({"caught": caught, "failed": failed, "total": zones.size()})


func scroll(step: int) -> void:
	var before: int = first
	show_from(first + step)
	if first != before:
		TAudio.play_ui(move_sound)


func _input(event: InputEvent) -> void:
	if is_closing or not is_top() or rows == null:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if not button.pressed or not rows.get_global_rect().has_point(button.position):
			_dragging = false
			return
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				_dragging = true
				_drag_rest = 0.0
			MOUSE_BUTTON_WHEEL_UP:
				scroll(-1)
				get_viewport().set_input_as_handled()
			MOUSE_BUTTON_WHEEL_DOWN:
				scroll(1)
				get_viewport().set_input_as_handled()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		drag(motion.relative.y)
		get_viewport().set_input_as_handled()


## A finger dragged `pixels` down (negative: up) on the rows: the list follows it a row at a time.
func drag(pixels: float) -> void:
	var step: float = drag_step if drag_step > 0.0 else _row_height()
	_drag_rest += pixels
	while _drag_rest >= step:
		_drag_rest -= step
		scroll(-1)
	while _drag_rest <= -step:
		_drag_rest += step
		scroll(1)


func _row_height() -> float:
	if row_nodes.is_empty():
		return 24.0
	var gap: float = float(rows.get_theme_constant(&"separation")) if rows is BoxContainer else 0.0
	return maxf(1.0, row_nodes[0].size.y + gap)
