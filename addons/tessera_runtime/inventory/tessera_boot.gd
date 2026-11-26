extends RefCounted

const ITEMS_ORDER: int = 10
const KEY_ITEMS_ORDER: int = 50


static func boot() -> void:
	TBagSection.shared()
	if TItems.pocket(TItems.POCKET_ITEMS) == null:
		TItems.register_pocket(TItemPocket.create(TItems.POCKET_ITEMS, "BAG_POCKET_ITEMS", ITEMS_ORDER))
	if TItems.pocket(TItems.POCKET_KEY_ITEMS) == null:
		TItems.register_pocket(TItemPocket.create(TItems.POCKET_KEY_ITEMS, "BAG_POCKET_KEY_ITEMS", KEY_ITEMS_ORDER))
	TItemScript.register_all()
