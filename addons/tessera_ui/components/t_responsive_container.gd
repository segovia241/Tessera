class_name TResponsiveContainer
extends Container
## Lays its children out in a row on wide screens and stacks them vertically when its own width is
## under [member stack_below]. Emits [signal breakpoint_changed] when the width crosses
## [constant TTokens.PHONE_MAX_WIDTH] or [constant TTokens.TABLET_MAX_WIDTH]. In a row, children
## with the expand flag share the free width by their stretch ratio.

signal breakpoint_changed(new_breakpoint: TTokens.Breakpoint)
signal stacked_changed(stacked: bool)

## Width under which children stack vertically.
@export var stack_below: int = TTokens.PHONE_MAX_WIDTH: set = set_stack_below
## Gap between children, in pixels.
@export var separation: int = TTokens.SPACE_M: set = set_separation

var current_breakpoint: TTokens.Breakpoint = TTokens.Breakpoint.DESKTOP
var is_stacked: bool = false


func set_stack_below(value: int) -> void:
	stack_below = value
	_update_mode()
	queue_sort()


func set_separation(value: int) -> void:
	separation = value
	update_minimum_size()
	queue_sort()


func _visible_children() -> Array[Control]:
	var list: Array[Control] = []
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null and c.visible and not c.top_level:
			list.append(c)
	return list


func _get_minimum_size() -> Vector2:
	var result: Vector2 = Vector2.ZERO
	var kids: Array[Control] = _visible_children()
	for i: int in kids.size():
		var m: Vector2 = kids[i].get_combined_minimum_size()
		result.x = maxf(result.x, m.x)
		if is_stacked:
			result.y += m.y + (separation if i > 0 else 0)
		else:
			result.y = maxf(result.y, m.y)
	return result


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_update_mode()
	elif what == NOTIFICATION_SORT_CHILDREN:
		_sort()


func _update_mode() -> void:
	var bp: TTokens.Breakpoint = TTokens.breakpoint_for_width(size.x)
	var stacked: bool = size.x < stack_below
	if stacked != is_stacked:
		is_stacked = stacked
		update_minimum_size()
		stacked_changed.emit(stacked)
	if bp != current_breakpoint:
		current_breakpoint = bp
		breakpoint_changed.emit(bp)


func _sort() -> void:
	var kids: Array[Control] = _visible_children()
	if kids.is_empty():
		return
	if is_stacked:
		var y: float = 0.0
		for c: Control in kids:
			var h: float = c.get_combined_minimum_size().y
			fit_child_in_rect(c, Rect2(0, y, size.x, h))
			y += h + separation
		return
	var fixed: float = 0.0
	var ratio_total: float = 0.0
	for c: Control in kids:
		if c.size_flags_horizontal & Control.SIZE_EXPAND:
			ratio_total += c.size_flags_stretch_ratio
		else:
			fixed += c.get_combined_minimum_size().x
	var free: float = maxf(0.0, size.x - fixed - separation * (kids.size() - 1))
	var x: float = 0.0
	for c: Control in kids:
		var m: Vector2 = c.get_combined_minimum_size()
		var w: float = m.x
		if c.size_flags_horizontal & Control.SIZE_EXPAND and ratio_total > 0.0:
			w = maxf(m.x, free * c.size_flags_stretch_ratio / ratio_total)
		var h: float = size.y
		var y: float = 0.0
		if not (c.size_flags_vertical & Control.SIZE_FILL):
			h = m.y
			y = round((size.y - h) / 2.0)
		fit_child_in_rect(c, Rect2(x, y, w, h))
		x += w + separation
