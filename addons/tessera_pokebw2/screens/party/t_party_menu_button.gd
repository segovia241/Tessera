class_name TPartyMenuButton
extends BaseButton
## One entry of the party menu: a frame, its lit version on top while it is the active entry (its
## opacity pulses) and the text.

@export var frame: NinePatchRect
## The lit frame, shown only on the active entry.
@export var glow: NinePatchRect
@export var label: Label
## Frame of an entry that is not active, and of the active one (drawn under `glow`).
@export var idle_texture: Texture2D
@export var active_texture: Texture2D

var entry_id: StringName = &""
var active: bool = false


func setup(id: StringName, text_key: String) -> void:
	entry_id = id
	if label != null:
		label.text = text_key


func set_active(value: bool) -> void:
	active = value
	if frame != null:
		frame.texture = active_texture if value else idle_texture
	if glow != null:
		glow.visible = value


## 0 shows the dim frame, 1 the lit one.
func set_pulse(amount: float) -> void:
	if glow != null:
		glow.modulate.a = clampf(amount, 0.0, 1.0)
