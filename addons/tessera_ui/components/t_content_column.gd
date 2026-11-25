class_name TContentColumn
extends Container
## Centers its children in a column no wider than [member max_width], with side padding that grows
## with the breakpoint (16 px on phones, 24 px on tablets, 32 px on desktop). Put it inside a
## ScrollContainer for scrolling pages.

## Widest the column may get.
@export var max_width: int = TTokens.CONTENT_MAX_WIDTH: set = set_max_width
## Space above the content.
@export var padding_top: int = TTokens.SPACE_XL: set = set_padding_top
## Space below the content.
@export var padding_bottom: int = TTokens.SPACE_XXXL: set = set_padding_bottom


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func set_max_width(value: int) -> void:
	max_width = value
	queue_sort()


func set_padding_top(value: int) -> void:
	padding_top = value
	update_minimum_size()
	queue_sort()


func set_padding_bottom(value: int) -> void:
	padding_bottom = value
	update_minimum_size()
	queue_sort()


func side_padding(width: float) -> int:
	match TTokens.breakpoint_for_width(width):
		TTokens.Breakpoint.PHONE:
			return TTokens.SPACE_L
		TTokens.Breakpoint.TABLET:
			return TTokens.SPACE_XL
	return TTokens.SPACE_XXL


func _get_minimum_size() -> Vector2:
	var result: Vector2 = Vector2.ZERO
	for child: Node in get_children():
		var c: Control = child as Control
		if c != null and c.visible:
			result = result.max(c.get_combined_minimum_size())
	return result + Vector2(TTokens.SPACE_L * 2, padding_top + padding_bottom)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var pad: int = side_padding(size.x)
		var width: float = minf(max_width, size.x - pad * 2.0)
		var rect: Rect2 = Rect2(round((size.x - width) / 2.0), padding_top, width, size.y - padding_top - padding_bottom)
		for child: Node in get_children():
			var c: Control = child as Control
			if c != null and c.visible:
				fit_child_in_rect(c, rect)
