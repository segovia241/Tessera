class_name TTitleMenuRow
extends Control
## One entry of the title menu. The scene is free to lay it out; a click or tap on it emits
## `pressed`. The row of Continue may hold `previews`, where the save's previews are placed.

signal pressed

## Shows the entry's name.
@export var title_label: Label
## Shown only while the row is the selected one. Optional: the screen's cursor marks it too.
@export var selected_frame: CanvasItem
## Shown only while the row is not the selected one (a frame the selected one replaces).
@export var idle_frame: CanvasItem
## Shown while the entry says it is new.
@export var new_mark: CanvasItem
## Where the previews of the save go, when this is the row of Continue.
@export var previews: Container
## Plays `pulse_animation` in a loop while the row is the selected one (the Kuronia rows darken and
## lighten); when the row is left it goes back to the animation's first frame. Optional.
@export var pulse: AnimationPlayer
@export var pulse_animation: StringName = &"selected"

var entry: TTitleMenu.Entry = null
var is_selected: bool = false


func _ready() -> void:
	set_selected(is_selected)


func setup(shown: TTitleMenu.Entry) -> void:
	entry = shown
	if title_label != null:
		title_label.text = shown.title_key
	if new_mark != null:
		new_mark.visible = shown.shows_new()
	set_selected(is_selected)


func set_selected(on: bool) -> void:
	is_selected = on
	if selected_frame != null:
		selected_frame.visible = on
	if idle_frame != null:
		idle_frame.visible = not on
	if pulse == null or not pulse.has_animation(pulse_animation) or not pulse.is_inside_tree():
		return
	if on:
		if pulse.current_animation != pulse_animation or not pulse.is_playing():
			pulse.play(pulse_animation)
	else:
		pulse.play(pulse_animation)
		pulse.seek(0.0, true)
		pulse.stop(true)


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
