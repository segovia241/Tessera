class_name TItemPocket
extends Resource
## One pocket of the bag: a named group of items with its own list. Register pockets with
## `TItems.register_pocket`; the bag screen shows them by `order`.

## Unique id: what `TItem.pocket` and the save use.
@export var id: StringName = &""
## Translation key of the name.
@export var title_key: String = ""
## Position among the pockets, lowest first.
@export var order: int = 0
## Picture a pocket tab may show.
@export var icon: Texture2D
## Most different items it holds. Negative: no limit.
@export var slot_limit: int = -1
## Most of one item it holds.
@export var stack_limit: int = 999


static func create(pocket_id: StringName, pocket_title_key: String, pocket_order: int) -> TItemPocket:
	var pocket: TItemPocket = TItemPocket.new()
	pocket.id = pocket_id
	pocket.title_key = pocket_title_key
	pocket.order = pocket_order
	return pocket
