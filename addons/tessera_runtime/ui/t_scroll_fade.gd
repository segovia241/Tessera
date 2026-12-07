class_name TScrollFade
extends Node
## Shows a fade at the top and another at the bottom of a scroll container only where the list
## goes on: the top one once it has been scrolled down, the bottom one while there is more below.
## A list that fits shows neither. The fades are nodes of the scene, placed and drawn by the design;
## an empty export is skipped.

## The container whose position is followed.
@export var scroll: ScrollContainer
## Shown while the list is scrolled away from its start.
@export var top_fade: CanvasItem
## Shown while there is more list below the visible part.
@export var bottom_fade: CanvasItem
## Pixels of difference that still count as being at the start or the end.
@export var tolerance: float = 1.0


func _ready() -> void:
	if scroll == null:
		return
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	bar.value_changed.connect(_on_changed)
	bar.changed.connect(refresh)
	scroll.resized.connect(refresh)
	refresh.call_deferred()


func refresh() -> void:
	if scroll == null:
		return
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	var range_end: float = bar.max_value - bar.page
	var scrollable: bool = range_end > tolerance
	if top_fade != null:
		top_fade.visible = scrollable and bar.value > tolerance
	if bottom_fade != null:
		bottom_fade.visible = scrollable and bar.value < range_end - tolerance


func _on_changed(_value: float) -> void:
	refresh()
