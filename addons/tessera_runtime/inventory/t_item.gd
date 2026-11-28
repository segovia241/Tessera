class_name TItem
extends Resource
## One kind of item the player can carry: what the bag, shops and scripts need to know about it.
## Save one per file (`.tres`) and register it with `TItems.register`, or build it in code. What
## using it does is not here: `field_effect` names a handler registered with `TItemUse`.
@warning_ignore_start("integer_division")

## Unique id, lowercase: what the save, scripts (`ITEM_POTION` is read as `potion`) and code use.
@export var id: StringName = &""
## The name: a translation key, or the text itself.
@export var name: String = ""
## The name for more than one: a translation key or the text itself. Empty uses `name`.
@export var plural_name: String = ""
## What the bag shows for the selected item: a translation key or the text itself.
@export_multiline var description: String = ""
## Id of the pocket (`TItemPocket.id`) it is kept in. An unknown pocket means the first one.
@export var pocket: StringName = &"items"
## What a shop charges for it. 0 means it is not sold.
@export var price: int = 0
## What a shop pays for it. Negative means half the price.
@export var sell_price: int = -1
## Picture shown in lists.
@export var icon: Texture2D
## Path of the picture, loaded the first time it is asked for. Used when `icon` is empty.
@export_file("*.png") var icon_path: String = ""
## Where the item goes inside its pocket when the pocket is sorted by type.
@export var sort_order: int = 0

@export_group("Flags")
## A key item cannot be tossed, sold or held.
@export var key_item: bool = false
## The bag shows how many there are. Off for things there is one of (a bicycle, a map).
@export var countable: bool = true
## Using it removes one from the bag.
@export var consumable: bool = true
## It can be given to a party member to hold.
@export var holdable: bool = true
## It can be registered for quick use.
@export var registrable: bool = false
## Free labels for a game's own rules (`berry`, `ball`, `machine`...).
@export var tags: PackedStringArray = PackedStringArray()

@export_group("Use")
## Name of the effect run by Use on the map (`TItemUse.register`). Empty: it has no use there.
@export var field_effect: StringName = &""
## Values the effect reads (an amount, a status...).
@export var effect_params: Dictionary = {}


func display_name(quantity: int = 1) -> String:
	var text: String = plural_name if quantity != 1 and not plural_name.is_empty() else name
	if text.is_empty():
		return String(id)
	return _translated(text)


func display_description() -> String:
	return _translated(description)


func get_icon() -> Texture2D:
	if icon != null:
		return icon
	if icon_path.is_empty() or not ResourceLoader.exists(icon_path):
		return null
	icon = load(icon_path) as Texture2D
	return icon


func sell_value() -> int:
	return sell_price if sell_price >= 0 else price / 2


func can_toss() -> bool:
	return not key_item


func can_hold() -> bool:
	return holdable and not key_item


func has_field_use() -> bool:
	return field_effect != &""


func has_tag(tag: String) -> bool:
	return tags.has(tag)


static func _translated(text: String) -> String:
	if text.is_empty() or text.length() > 96 or text.contains(" ") or text != text.to_upper() or not text.contains("_"):
		return text
	return str(TranslationServer.translate(StringName(text)))
