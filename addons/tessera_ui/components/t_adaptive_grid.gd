class_name TAdaptiveGrid
extends Container
## Grid that picks its column count from its width: as many columns of at least
## [member min_column_width] as fit, up to [member max_columns]. Children in a row share its
## height, so cards line up.

signal columns_changed(count: int)

## Narrowest a column may get before the grid drops a column.
@export var min_column_width: int = 320: set = set_min_column_width
## Upper bound for the number of columns.
@export var max_columns: int = 3: set = set_max_columns
## Gap between cells, in pixels.
@export var gap: int = TTokens.SPACE_L: set = set_gap

var columns: int = 1


func set_min_column_width(value: int) -> void:
	min_column_width = maxi(1, value)
	_relayout()


func set_max_columns(value: int) -> void:
	max_columns = maxi(1, value)
	_relayout()


func set_gap(value: int) -> void:
	gap = value
	_relayout()


func _relayout() -> void:
	_recount()
	update_minimum_size()
	queue_sort()


func _visible_children() -> Array[Control]:
	var list: Array[Control] = []
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null and c.visible and not c.top_level:
			list.append(c)
	return list


func _columns_for(width: float) -> int:
	return clampi(int(floor((width + gap) / float(min_column_width + gap))), 1, maxi(1, max_columns))


func _row_heights(kids: Array[Control]) -> PackedFloat32Array:
	var heights: PackedFloat32Array = PackedFloat32Array()
	var count: int = ceili(kids.size() / float(columns))
	heights.resize(count)
	for i: int in kids.size():
		var r: int = int(i / float(columns))
		heights[r] = maxf(heights[r], kids[i].get_combined_minimum_size().y)
	return heights


func _get_minimum_size() -> Vector2:
	var kids: Array[Control] = _visible_children()
	var result: Vector2 = Vector2.ZERO
	for c: Control in kids:
		result.x = maxf(result.x, c.get_combined_minimum_size().x)
	var heights: PackedFloat32Array = _row_heights(kids)
	for i: int in heights.size():
		result.y += heights[i] + (gap if i > 0 else 0)
	return result


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_recount()
	elif what == NOTIFICATION_SORT_CHILDREN:
		_sort()


func _recount() -> void:
	var c: int = _columns_for(size.x)
	if c != columns:
		columns = c
		update_minimum_size()
		columns_changed.emit(c)


func _sort() -> void:
	var kids: Array[Control] = _visible_children()
	var heights: PackedFloat32Array = _row_heights(kids)
	var cell_w: float = (size.x - gap * (columns - 1)) / float(columns)
	var y: float = 0.0
	for r: int in heights.size():
		for col: int in columns:
			var i: int = r * columns + col
			if i >= kids.size():
				break
			fit_child_in_rect(kids[i], Rect2(round(col * (cell_w + gap)), y, floor(cell_w), heights[r]))
		y += heights[r] + gap
