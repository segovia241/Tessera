class_name TBagArt
extends Resource
## Pictures of the bag by pocket id, for one look of the bag (a boy's, a girl's). A pocket tab
## shows `normal`, `hovered` while the pointer is over it and `open` while it is the pocket shown;
## the bag screen's big picture shows `open` of the current pocket. A pocket missing from a
## dictionary has no picture.

## Pocket id to its picture while not chosen.
@export var normal: Dictionary[StringName, Texture2D] = {}
## Pocket id to its picture while the pointer is over its tab.
@export var hovered: Dictionary[StringName, Texture2D] = {}
## Pocket id to its picture while it is the pocket shown.
@export var open: Dictionary[StringName, Texture2D] = {}


func picture(pocket: StringName, is_open: bool, is_hovered: bool = false) -> Texture2D:
	var found: Texture2D = null
	if is_open:
		found = open.get(pocket)
	elif is_hovered:
		found = hovered.get(pocket)
	return found if found != null else normal.get(pocket)
