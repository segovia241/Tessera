class_name TToast
extends PanelContainer
## Short message that slides in at the bottom of the overlay host and hides itself. Only one toast
## is shown at a time. Use [method show_message].

signal action_pressed
signal dismissed

const KIND_INFO: StringName = &"info"
const KIND_SUCCESS: StringName = &"success"
const KIND_ERROR: StringName = &"error"
const META_KEY: StringName = &"t_toast"

## Seconds before the toast hides itself.
@export var duration: float = 3.5

var kind: StringName = KIND_INFO
var label: Label
var action_button: Button
var _icon: TextureRect
var _host: Control
var _dismissed: bool = false


func _init() -> void:
	theme_type_variation = TTokens.TOAST_PANEL
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
	add_child(row)
	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	label = TUi.wrapped_label("", TTokens.TOAST_TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	action_button = TUi.button("", TTokens.TOAST_BUTTON)
	action_button.visible = false
	action_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action_button.pressed.connect(func() -> void:
		action_pressed.emit()
		dismiss())
	row.add_child(action_button)
	minimum_size_changed.connect(_layout)


static func show_message(from: Node, text: String, p_kind: StringName = KIND_INFO,
		action_text: String = "", action: Callable = Callable(), p_duration: float = 3.5) -> TToast:
	var host: Control = TUi.overlay_host(from)
	if host == null:
		host = from as Control
	if host == null:
		return null
	if host.has_meta(META_KEY):
		var previous: TToast = host.get_meta(META_KEY) as TToast
		if is_instance_valid(previous):
			previous.dismiss()
	var t: TToast = TToast.new()
	t.kind = p_kind
	t.duration = p_duration
	t.label.text = text
	if not action_text.is_empty():
		t.action_button.text = action_text
		t.action_button.visible = true
		if action.is_valid():
			t.action_pressed.connect(action)
	t._attach(host)
	return t


func dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	if is_instance_valid(_host) and _host.has_meta(META_KEY) and _host.get_meta(META_KEY) == self:
		_host.remove_meta(META_KEY)
	dismissed.emit()
	if is_inside_tree():
		var tween: Tween = create_tween()
		tween.tween_property(self, ^"modulate:a", 0.0, 0.15)
		tween.tween_callback(queue_free)
	else:
		queue_free()


func _attach(host: Control) -> void:
	_host = host
	host.set_meta(META_KEY, self)
	host.add_child(self)
	host.resized.connect(_layout)
	_icon.texture = TIcons.texture(&"check" if kind == KIND_SUCCESS else (&"warning" if kind == KIND_ERROR else &"info"))
	var tint: StringName = &"success" if kind == KIND_SUCCESS else (&"danger" if kind == KIND_ERROR else &"toast_action")
	_icon.self_modulate = get_theme_color(tint, TTokens.COLORS_TYPE)
	_layout()
	modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", 1.0, 0.15)
	if duration > 0.0:
		get_tree().create_timer(duration).timeout.connect(dismiss)


func _layout() -> void:
	if not is_instance_valid(_host):
		return
	var area: Vector2 = _host.size
	var gutter: float = float(TTokens.SPACE_L)
	var width: float = minf(480.0, area.x - gutter * 2.0)
	size = Vector2(width, 0)
	var height: float = get_combined_minimum_size().y
	size = Vector2(width, height)
	position = Vector2(round((area.x - width) / 2.0), area.y - height - TTokens.SPACE_XL)
