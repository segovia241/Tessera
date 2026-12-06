class_name TBw2Items
extends RefCounted
## The items of Black 2 / White 2 for the generic inventory: its pockets, and a source that makes
## a `TItem` on demand from `data/items.json` (name, description, pocket, price and effects of
## each B2W2 item) and from the battle dex for held items newer than B2W2. Nothing loads until an
## item is asked for.

const DATA_PATH: String = "res://addons/tessera_pokebw2/items/data/items.json"
## Key items newer than B2W2 the game needs (the fusion items of Necrozma and Calyrex), in the same
## shape as `DATA_PATH`.
const NEWER_PATH: String = "res://addons/tessera_pokebw2/items/data/items_newer.json"
const ICON_DIRS: PackedStringArray = ["res://assets/bw2/items", "res://templates/pokebw2/assets/bw2/items"]
const DEX_TABLE: String = "items"
const POCKET_MEDICINE: StringName = &"medicine"
const POCKET_TMS_HMS: StringName = &"tms_hms"
const POCKET_BERRIES: StringName = &"berries"
const MEDICINE_ORDER: int = 20
const TMS_HMS_ORDER: int = 30
const BERRIES_ORDER: int = 40
const EFFECT_MEDICINE: StringName = &"bw2_medicine"
const EFFECT_PREFIX: String = "bw2_field_"
const FIELD_MEDICINE: int = 1
const FIELD_BERRY: int = 8
const TAG_BERRY: String = "berry"
const TAG_MACHINE: String = "machine"
const TAG_BALL: String = "ball"
## Items used on the Pokémon in battle (`BagItemRaiseStat`, `BagItemDireHit`, `BagItemGuardSpec`):
## X items, Dire Hit, Guard Spec.
const TAG_BATTLE_ITEM: String = "battle_item"
## The X items' parameters and the stage each raises.
const BATTLE_STAGES: Dictionary[String, String] = {"attack_stages": "atk", "defense_stages": "def",
	"sp_attack_stages": "spa", "sp_defense_stages": "spd", "speed_stages": "spe", "accuracy_stages": "accuracy"}
const BATTLE_CRIT: String = "crit_stages"
const BATTLE_GUARD: String = "guard_spec"

static var _data: Dictionary = {}
static var _loaded: bool = false


static func register() -> void:
	TItems.register_pocket(TItemPocket.create(POCKET_MEDICINE, "BW2BAG_POCKET_MEDICINE", MEDICINE_ORDER))
	TItems.register_pocket(TItemPocket.create(POCKET_TMS_HMS, "BW2BAG_POCKET_TMS_HMS", TMS_HMS_ORDER))
	TItems.register_pocket(TItemPocket.create(POCKET_BERRIES, "BW2BAG_POCKET_BERRIES", BERRIES_ORDER))
	TItems.add_source(resolve, list_ids)


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH)) if FileAccess.file_exists(DATA_PATH) else null
		_data = parsed as Dictionary if parsed is Dictionary else {}
		var newer: Variant = JSON.parse_string(FileAccess.get_file_as_string(NEWER_PATH)) if FileAccess.file_exists(NEWER_PATH) else null
		if newer is Dictionary:
			_data.merge(newer as Dictionary)
	return _data


static func list_ids() -> PackedStringArray:
	var seen: Dictionary[String, bool] = {}
	for key: Variant in data():
		seen[str(key)] = true
	for id: String in BattleDex.get_all_ids(DEX_TABLE):
		seen[id] = true
	return PackedStringArray(seen.keys())


static func resolve(id: StringName) -> TItem:
	var key: String = String(id)
	var entry: Variant = data().get(key)
	var in_dex: bool = ResourceLoader.exists(BattleDex.entry_path(DEX_TABLE, key))
	if not entry is Dictionary and not in_dex:
		return null
	var item: TItem = TItem.new()
	item.id = id
	item.icon_path = icon_path(key)
	var dex_item: BattleItem = BattleDex.get_item(key) if in_dex else null
	if entry is Dictionary:
		_fill(item, entry as Dictionary)
	if dex_item != null:
		if not dex_item.name.is_empty():
			item.name = dex_item.name
		if dex_item.is_berry and not item.tags.has(TAG_BERRY):
			item.tags.append(TAG_BERRY)
		if dex_item.is_pokeball:
			item.tags.append(TAG_BALL)
	if item.name.is_empty():
		item.name = key
	if TBw2Fusion.is_fusion_item(key):
		item.field_effect = TBw2Fusion.EFFECT
	return item


static func icon_path(id: String) -> String:
	for dir: String in ICON_DIRS:
		var path: String = dir.path_join(id + ".png")
		if ResourceLoader.exists(path):
			return path
	return ""


## Whether the module can carry out everything a medicine's effects say.
## Whether `effects` are those of an item used on the Pokémon in battle (`TAG_BATTLE_ITEM`).
static func is_battle_item(effects: Dictionary) -> bool:
	for key: String in BATTLE_STAGES:
		if int(effects.get(key, 0)) > 0:
			return true
	return int(effects.get(BATTLE_CRIT, 0)) > 0 or bool(effects.get(BATTLE_GUARD, false))


static func is_supported_medicine(effects: Dictionary) -> bool:
	if effects.is_empty():
		return false
	if effects.get(TBw2ItemEffects.LEVEL_UP, false) == true or effects.has(TBw2ItemEffects.EXP_CANDY):
		return true
	var does_something: bool = false
	for key: Variant in effects:
		var effect: String = str(key)
		if effect.begins_with("friendship"):
			continue
		if not TBw2ItemEffects.SUPPORTED.has(effect):
			return false
		does_something = true
	return does_something


## Puts an item taken from a Pokémon back in the bag (`TPartyItems.store`).
static func store(item_id: String) -> bool:
	var id: StringName = TItems.find(item_id)
	return id != &"" and TBag.current().add(id)


static func _fill(item: TItem, entry: Dictionary) -> void:
	item.name = str(entry.get("n", ""))
	item.plural_name = str(entry.get("p", ""))
	item.description = str(entry.get("d", ""))
	item.pocket = StringName(str(entry.get("k", TItems.POCKET_ITEMS)))
	item.price = int(entry.get("c", 0))
	item.sort_order = int(entry.get("s", 0))
	item.registrable = int(entry.get("r", 0)) != 0
	var important: bool = int(entry.get("i", 0)) != 0
	item.key_item = item.pocket == TItems.POCKET_KEY_ITEMS
	item.holdable = not important
	item.countable = item.pocket != TItems.POCKET_KEY_ITEMS and item.pocket != POCKET_TMS_HMS
	item.consumable = item.countable
	if item.pocket == POCKET_BERRIES:
		item.tags.append(TAG_BERRY)
	if item.pocket == POCKET_TMS_HMS:
		item.tags.append(TAG_MACHINE)
	var field: int = int(entry.get("f", 0))
	var effects: Variant = entry.get("e")
	if (field == FIELD_MEDICINE or field == FIELD_BERRY) and effects is Dictionary and is_supported_medicine(effects as Dictionary):
		item.field_effect = EFFECT_MEDICINE
		item.effect_params = (effects as Dictionary).duplicate()
	elif field == 0 and effects is Dictionary and is_battle_item(effects as Dictionary):
		item.effect_params = (effects as Dictionary).duplicate()
		item.tags.append(TAG_BATTLE_ITEM)
	elif field != 0:
		item.field_effect = StringName(EFFECT_PREFIX + str(field))
		if effects is Dictionary:
			item.effect_params = (effects as Dictionary).duplicate()
