class_name TBagSection
extends TSaveSection
## The save section of the bag (`tessera.bag`). `shared()` is the one registered in `TSave`; its
## `bag` is what `TBag.current()` returns. The bag object stays the same across new games and
## loads, so screens and scripts may keep a reference.

const ID: StringName = &"tessera.bag"
const VERSION: int = 1
const SUMMARY_MONEY: String = "money"
const SUMMARY_ITEMS: String = "items"

static var _shared: TBagSection = null

var bag: TBag = TBag.new()


func _init() -> void:
	id = ID
	version = VERSION


## The registered section, created and registered on first use.
static func shared() -> TBagSection:
	if _shared == null or TSave.get_section(ID) != _shared:
		var existing: TBagSection = TSave.get_section(ID) as TBagSection
		if existing != null:
			_shared = existing
		else:
			_shared = TBagSection.new()
			var error: Error = TSave.register_section(_shared)
			if error != OK:
				push_warning("TBagSection: could not register the bag section (%s)" % error_string(error))
	return _shared


func reset() -> void:
	bag.clear()


func write() -> Dictionary:
	return bag.to_data()


func read(data: Dictionary) -> void:
	bag.from_data(data)


func summary() -> Dictionary:
	return {SUMMARY_MONEY: bag.money, SUMMARY_ITEMS: bag.item_count()}
