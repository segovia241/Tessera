@tool
class_name TMessageFrame
extends Container
## A window drawn from a tile sheet at a whole-number scale: the corners keep their size and the
## edges and the centre are repeated, never stretched, as a console draws a window out of tiles.
## Without a texture it is a flat box. Its children are fitted inside the margins, and it grows to
## hold them.

## Tile sheet: corners and edges around a centre tile.
@export var texture: Texture2D:
	set(value):
		texture = value
		_changed()
## Left, top, right and bottom parts of the texture that are not repeated, in texture pixels.
@export var margins: Vector4i = Vector4i(8, 8, 8, 8):
	set(value):
		margins = value.max(Vector4i.ZERO)
		_changed()
## Whole-number scale the texture is drawn at.
@export_range(1, 8) var pixel_scale: int = 1:
	set(value):
		pixel_scale = maxi(1, value)
		_changed()
## Extra space between the margins and the children (left, top, right, bottom), in screen pixels.
@export var padding: Vector4i = Vector4i.ZERO:
	set(value):
		padding = value
		_changed()
## Fill when there is no texture.
@export var fill_color: Color = Color(0.97, 0.97, 0.97):
	set(value):
		fill_color = value
		queue_redraw()
## Border when there is no texture.
@export var border_color: Color = Color(0.16, 0.19, 0.26):
	set(value):
		border_color = value
		queue_redraw()
## Border thickness when there is no texture, in texture pixels.
@export_range(0, 8) var border_width: int = 1:
	set(value):
		border_width = value
		queue_redraw()


func apply_style(style: TMessageStyle, choices: bool = false) -> void:
	texture = style.choice_frame if choices else style.frame
	margins = style.choice_margins if choices else style.frame_margins
	pixel_scale = style.pixel_scale
	fill_color = style.fill_color
	border_color = style.border_color
	border_width = style.border_width


## Left, top, right and bottom space kept around the children, in screen pixels.
func insets() -> Vector4i:
	return margins * pixel_scale + padding


func content_rect() -> Rect2:
	var inset: Vector4i = insets()
	var origin: Vector2 = Vector2(inset.x, inset.y)
	return Rect2(origin, (size - origin - Vector2(inset.z, inset.w)).max(Vector2.ZERO))


func _get_minimum_size() -> Vector2:
	var inner: Vector2 = Vector2.ZERO
	for child: Node in get_children():
		var control: Control = child as Control
		if control != null and control.visible and not control.top_level:
			inner = inner.max(control.get_combined_minimum_size())
	var inset: Vector4i = insets()
	return inner + Vector2(inset.x + inset.z, inset.y + inset.w)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		fit_children()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()


## Places the children inside the margins now, without waiting for the next layout pass.
func fit_children() -> void:
	var area: Rect2 = content_rect()
	for child: Node in get_children():
		var control: Control = child as Control
		if control != null and not control.top_level:
			fit_child_in_rect(control, area)


func _changed() -> void:
	update_minimum_size()
	queue_sort()
	queue_redraw()


func _draw() -> void:
	if texture == null:
		_draw_flat()
		return
	var tex: Vector2i = Vector2i(texture.get_size())
	var s: int = pixel_scale
	var left: int = mini(margins.x, tex.x)
	var top: int = mini(margins.y, tex.y)
	var right: int = mini(margins.z, tex.x - left)
	var bottom: int = mini(margins.w, tex.y - top)
	var src_x: PackedInt32Array = PackedInt32Array([0, left, tex.x - right, tex.x])
	var src_y: PackedInt32Array = PackedInt32Array([0, top, tex.y - bottom, tex.y])
	var dst_x: PackedInt32Array = PackedInt32Array([0, left * s, int(size.x) - right * s, int(size.x)])
	var dst_y: PackedInt32Array = PackedInt32Array([0, top * s, int(size.y) - bottom * s, int(size.y)])
	for row: int in 3:
		for column: int in 3:
			var src: Rect2i = Rect2i(src_x[column], src_y[row], src_x[column + 1] - src_x[column], src_y[row + 1] - src_y[row])
			var dst: Rect2i = Rect2i(dst_x[column], dst_y[row], dst_x[column + 1] - dst_x[column], dst_y[row + 1] - dst_y[row])
			_draw_tiled(src, dst)


func _draw_tiled(src: Rect2i, dst: Rect2i) -> void:
	if src.size.x <= 0 or src.size.y <= 0 or dst.size.x <= 0 or dst.size.y <= 0:
		return
	var s: int = pixel_scale
	var y: int = 0
	while y < dst.size.y:
		var h: int = mini(src.size.y * s, dst.size.y - y)
		var x: int = 0
		while x < dst.size.x:
			var w: int = mini(src.size.x * s, dst.size.x - x)
			draw_texture_rect_region(texture, Rect2(dst.position.x + x, dst.position.y + y, w, h),
				Rect2(src.position.x, src.position.y, float(w) / s, float(h) / s))
			x += src.size.x * s
		y += src.size.y * s


func _draw_flat() -> void:
	var border: int = border_width * pixel_scale
	draw_rect(Rect2(Vector2.ZERO, size), border_color if border > 0 else fill_color)
	if border > 0:
		draw_rect(Rect2(Vector2(border, border), (size - Vector2(border, border) * 2.0).max(Vector2.ZERO)), fill_color)
