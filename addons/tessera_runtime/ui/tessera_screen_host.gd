class_name TesseraScreenHost
extends Control
## Shows scenes designed at a fixed base resolution (640x360 by default) in a window of any size:
## they render in a `SubViewport` of the base size that is scaled as a whole and centred, with
## `letterbox_color` around it. Nothing inside is laid out against the window, so maximizing,
## fullscreen, another aspect ratio or running inside the Tessera app never move things out of
## place. Add the content to `viewport`.
## When the game is drawn at the window's resolution (`display/window/stretch/mode="canvas_items"`,
## the HD drawing chosen when the project is made), the `SubViewport` renders that many times bigger
## while its 2D content still sees the base size (`size_2d_override`), so the screens are as sharp as
## the rest of the game and their layout, in base pixels, does not change.

enum ScaleMode { INTEGER, FIT }

const SIZE_SETTING: String = "tessera/ui/screen_size"
const DEFAULT_SIZE: Vector2i = Vector2i(640, 360)

## The resolution the content is designed for.
@export var base_size: Vector2i = DEFAULT_SIZE:
	set(value):
		base_size = value.max(Vector2i.ONE)
		if viewport != null:
			viewport.size = base_size
			container.size = Vector2(base_size)
			relayout()
## `INTEGER` keeps pixels square and equal (whole-number scales; below 1x it fits instead); `FIT`
## fills as much of the window as the aspect ratio allows.
@export var scale_mode: ScaleMode = ScaleMode.INTEGER:
	set(value):
		scale_mode = value
		relayout()
@export var letterbox_color: Color = Color.BLACK
## The window pixels one base pixel is drawn with; 0 takes it from the window
## (`resolution_scale_for`). For tests and tools.
@export var resolution_scale_override: float = 0.0
## Lets what is behind the host show through: no letterbox and a transparent content background.
## `TGameScreens` turns it on while no opaque screen is open (a message box over the map).
@export var see_through: bool = false:
	set(value):
		see_through = value
		if viewport != null:
			viewport.transparent_bg = value
		queue_redraw()

var container: SubViewportContainer = null
var viewport: SubViewport = null
var content_scale: float = 1.0
## How many pixels of the window one base pixel is drawn with (1 when the game draws at its base
## resolution; see `resolution_scale_for`).
var resolution_scale: float = 1.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	container = SubViewportContainer.new()
	container.name = &"Container"
	container.stretch = false
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.focus_mode = Control.FOCUS_NONE
	add_child(container)
	viewport = SubViewport.new()
	viewport.name = &"Viewport"
	viewport.size = base_size
	viewport.transparent_bg = false
	viewport.handle_input_locally = false
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	viewport.snap_2d_transforms_to_pixel = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	container.size = Vector2(base_size)


func _ready() -> void:
	get_tree().root.size_changed.connect(relayout)
	relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		relayout()


func _draw() -> void:
	if not see_through:
		draw_rect(Rect2(Vector2.ZERO, size), letterbox_color)


## The pixels of `window` one base pixel takes when the game is drawn at the window's resolution
## (`canvas_items` stretch), else 1.
static func resolution_scale_for(window: Window) -> float:
	if window == null or window.content_scale_mode != Window.CONTENT_SCALE_MODE_CANVAS_ITEMS:
		return 1.0
	return maxf(1.0, window.get_final_transform().get_scale().y)


## The base resolution of the project (`tessera/ui/screen_size`), 640x360 when unset.
static func project_size() -> Vector2i:
	var value: Variant = ProjectSettings.get_setting(SIZE_SETTING, DEFAULT_SIZE)
	if value is Vector2i:
		return (value as Vector2i).max(Vector2i.ONE)
	if value is Vector2:
		return Vector2i(value as Vector2).max(Vector2i.ONE)
	return DEFAULT_SIZE


## The scale that shows `base` inside `window` with `mode`.
static func scale_for(window: Vector2, base: Vector2i, mode: ScaleMode) -> float:
	if base.x <= 0 or base.y <= 0 or window.x <= 0.0 or window.y <= 0.0:
		return 1.0
	var ratio: float = minf(window.x / base.x, window.y / base.y)
	if mode == ScaleMode.INTEGER and ratio >= 1.0:
		return floorf(ratio)
	return ratio


func relayout() -> void:
	if container == null:
		return
	content_scale = scale_for(size, base_size, scale_mode)
	if resolution_scale_override > 0.0:
		resolution_scale = resolution_scale_override
	elif is_inside_tree():
		resolution_scale = resolution_scale_for(get_tree().root)
	var drawn: Vector2i = Vector2i((Vector2(base_size) * resolution_scale).round())
	if viewport.size != drawn:
		viewport.size = drawn
		container.size = Vector2(drawn)
	viewport.size_2d_override = base_size if drawn != base_size else Vector2i.ZERO
	viewport.size_2d_override_stretch = drawn != base_size
	container.scale = Vector2.ONE * (content_scale / resolution_scale)
	container.position = ((size - Vector2(base_size) * content_scale) * 0.5).floor()
	queue_redraw()


## Where the content is drawn, in this control's coordinates.
func content_rect() -> Rect2:
	return Rect2(container.position, Vector2(base_size) * content_scale)
