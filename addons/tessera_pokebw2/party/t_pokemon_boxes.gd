class_name TPokemonBoxes
extends TSaveSection
## The PC boxes, minimal: where a caught Pokémon goes when the party is full (`BoxSaveAccessor`
## of Black 2 / White 2: 24 boxes of 30). Saved as the section `pokebw2.boxes`. There is no PC
## screen yet; `deposit` fills the first box with room, as `BoxSaveAccessor_GetNextFreeBoxSlot`.

const ID: StringName = &"pokebw2.boxes"
const VERSION: int = 1
const BOX_COUNT: int = 24
const BOX_SIZE: int = 30
const KEY_BOXES: String = "boxes"
const KEY_NAMES: String = "names"
const NAME_KEY: String = "BW2_BOX_NAME"

static var _shared: TPokemonBoxes = null

## One list per box, without gaps.
var boxes: Array[Array] = []
## A name per box; "" uses `NAME_KEY` ("BOX {number}").
var names: PackedStringArray = PackedStringArray()


func _init() -> void:
	id = ID
	version = VERSION
	reset()


## The registered section, created and registered on first use.
static func shared() -> TPokemonBoxes:
	if _shared == null or TSave.get_section(ID) != _shared:
		var existing: TPokemonBoxes = TSave.get_section(ID) as TPokemonBoxes
		if existing != null:
			_shared = existing
		else:
			_shared = TPokemonBoxes.new()
			var error: Error = TSave.register_section(_shared)
			if error != OK:
				push_warning("TPokemonBoxes: could not register the boxes section (%s)" % error_string(error))
	return _shared


func reset() -> void:
	boxes.clear()
	names = PackedStringArray()
	for i: int in BOX_COUNT:
		boxes.append([])
		names.append("")


## Puts `pokemon` in the first box with room. Returns the box index, -1 when every box is full.
func deposit(pokemon: TPokemon) -> int:
	if pokemon == null:
		return -1
	for i: int in boxes.size():
		if boxes[i].size() < BOX_SIZE:
			boxes[i].append(pokemon)
			return i
	return -1


func is_full() -> bool:
	for box: Array in boxes:
		if box.size() < BOX_SIZE:
			return false
	return true


func count() -> int:
	var total: int = 0
	for box: Array in boxes:
		total += box.size()
	return total


func at(box: int, slot: int) -> TPokemon:
	if box < 0 or box >= boxes.size() or slot < 0 or slot >= boxes[box].size():
		return null
	return boxes[box][slot] as TPokemon


func box_name(box: int) -> String:
	if box >= 0 and box < names.size() and not names[box].is_empty():
		return names[box]
	return str(TranslationServer.translate(NAME_KEY)).format({"number": box + 1})


func write() -> Dictionary:
	var list: Array = []
	for box: Array in boxes:
		var saved: Array = []
		for pokemon: Variant in box:
			if pokemon is TPokemon:
				saved.append((pokemon as TPokemon).to_dict())
		list.append(saved)
	return {KEY_BOXES: list, KEY_NAMES: Array(names)}


func read(data: Dictionary) -> void:
	reset()
	var list: Variant = data.get(KEY_BOXES)
	if list is Array:
		for i: int in mini((list as Array).size(), BOX_COUNT):
			var saved: Variant = (list as Array)[i]
			if not saved is Array:
				continue
			for entry: Variant in saved as Array:
				if entry is Dictionary and boxes[i].size() < BOX_SIZE:
					var pokemon: TPokemon = TPokemon.from_dict(entry as Dictionary)
					if pokemon != null:
						boxes[i].append(pokemon)
	var saved_names: Variant = data.get(KEY_NAMES)
	if saved_names is Array:
		for i: int in mini((saved_names as Array).size(), BOX_COUNT):
			names[i] = str((saved_names as Array)[i])


func summary() -> Dictionary:
	return {"count": count()}
