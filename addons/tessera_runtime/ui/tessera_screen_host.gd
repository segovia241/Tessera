class_name TesseraScreenHost
extends Control
## Shows scenes designed at a fixed base resolution (640x360 by default) in a window of any size:
## they render in a `SubViewport` of the base size that is scaled as a whole and centred, with
## `letterbox_color` around it. Nothing inside is laid out against the window, so maximizing,
## fullscreen, another aspect ratio, the HD render mode or running inside the Tessera app never
## move things out of place. Add the content to `viewport`. When a map is drawn by a
## `TesseraWorldView` at the same base resolution (the HD render mode, phones), the content takes the
## world's very rectangle and whole-number scale, so screens and the map line up as one 16:9 picture.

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
	relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		relayout()


func _draw() -> void:
	if not see_through:
		draw_rect(Rect2(Vector2.ZERO, size), letterbox_color)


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
	var world: Rect2 = _world_rect_here()
	if world.has_area():
		content_scale = world.size.x / float(base_size.x)
		container.scale = Vector2(content_scale, content_scale)
		container.position = world.position
	else:
		content_scale = scale_for(size, base_size, scale_mode)
		container.scale = Vector2(content_scale, content_scale)
		container.position = ((size - Vector2(base_size) * content_scale) * 0.5).floor()
	_world_seen = world
	queue_redraw()


var _world_seen: Rect2 = Rect2()


## The rectangle the running map's world view draws in, in this control's coordinates; empty when
## there is none or it draws another base resolution.
func _world_rect_here() -> Rect2:
	if not is_inside_tree():
		return Rect2()
	var view: TesseraWorldView = TesseraWorldView.active(get_tree())
	if view == null or view.base_size != base_size or not view.world_rect.has_area():
		return Rect2()
	var to_local: Transform2D = (get_viewport().get_final_transform() * get_global_transform_with_canvas()).affine_inverse()
	var a: Vector2 = to_local * Vector2(view.world_rect.position)
	var b: Vector2 = to_local * Vector2(view.world_rect.end)
	return Rect2(a, b - a)


func _process(_delta: float) -> void:
	if is_visible_in_tree() and _world_rect_here() != _world_seen:
		relayout()


## Where the content is drawn, in this control's coordinates.
func content_rect() -> Rect2:
	return Rect2(container.position, Vector2(base_size) * content_scale)
