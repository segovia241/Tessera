class_name TPokemonBoxes
extends TSaveSection
## The PC boxes: `BOX_COUNT` boxes of `BOX_SIZE` slots (6 by 5, as Black 2 / White 2 and the later
## games), each slot a Pokémon or empty, so a box keeps the places the player gave its Pokémon. A
## box has a name ("" uses `NAME_KEY`, "BOX {number}") and a wallpaper (an index of the screen's
## wallpapers). Saved as the section `pokebw2.boxes`; version 1 (lists without gaps) is read as the
## first slots of each box.
##
## `deposit` puts a Pokémon in the first free slot of the first box with room (from `start_box`), as
## `BoxSaveAccessor_GetNextFreeBoxSlot`. The storage screen (`TBoxScreen`) uses `at`, `put`, `take`,
## `swap` and `move`.

const ID: StringName = &"pokebw2.boxes"
const VERSION: int = 2
const BOX_COUNT: int = 24
const BOX_SIZE: int = 30
const COLUMNS: int = 6
const KEY_BOXES: String = "boxes"
const KEY_NAMES: String = "names"
const KEY_WALLPAPERS: String = "wallpapers"
const NAME_KEY: String = "BW2_BOX_NAME"
## Wallpapers the boxes start with, one after another (B2W2 gives the first boxes different ones).
const WALLPAPER_COUNT: int = 24

static var _shared: TPokemonBoxes = null

## One Array of `BOX_SIZE` entries per box: a TPokemon or null.
var boxes: Array[Array] = []
var names: PackedStringArray = PackedStringArray()
var wallpapers: PackedInt32Array = PackedInt32Array()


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
	wallpapers = PackedInt32Array()
	for i: int in BOX_COUNT:
		var box: Array = []
		box.resize(BOX_SIZE)
		boxes.append(box)
		names.append("")
		wallpapers.append(i % WALLPAPER_COUNT)


## Puts `pokemon` in the first free slot, from box `start_box` on (wrapping). Returns the box, or -1
## when every box is full.
func deposit(pokemon: TPokemon, start_box: int = 0) -> int:
	if pokemon == null:
		return -1
	for step: int in BOX_COUNT:
		var box: int = (start_box + step) % BOX_COUNT
		var slot: int = first_free(box)
		if slot >= 0:
			boxes[box][slot] = pokemon
			return box
	return -1


## The first empty slot of `box`, or -1.
func first_free(box: int) -> int:
	if not _valid_box(box):
		return -1
	for slot: int in BOX_SIZE:
		if boxes[box][slot] == null:
			return slot
	return -1


func is_full() -> bool:
	for box: int in BOX_COUNT:
		if first_free(box) >= 0:
			return false
	return true


func count() -> int:
	var total: int = 0
	for box: int in BOX_COUNT:
		total += count_in(box)
	return total


func count_in(box: int) -> int:
	var total: int = 0
	if _valid_box(box):
		for entry: Variant in boxes[box]:
			if entry != null:
				total += 1
	return total


func at(box: int, slot: int) -> TPokemon:
	if not _valid(box, slot):
		return null
	return boxes[box][slot] as TPokemon


## Puts `pokemon` (or nothing) in a slot; returns what was there.
func put(box: int, slot: int, pokemon: TPokemon) -> TPokemon:
	if not _valid(box, slot):
		return pokemon
	var was: TPokemon = boxes[box][slot] as TPokemon
	boxes[box][slot] = pokemon
	return was


## Empties a slot and returns its Pokémon.
func take(box: int, slot: int) -> TPokemon:
	return put(box, slot, null)


## Swaps two slots (of the same box or not).
func swap(box_a: int, slot_a: int, box_b: int, slot_b: int) -> void:
	if not _valid(box_a, slot_a) or not _valid(box_b, slot_b):
		return
	var a: Variant = boxes[box_a][slot_a]
	boxes[box_a][slot_a] = boxes[box_b][slot_b]
	boxes[box_b][slot_b] = a


## Moves the Pokémon of a slot to another (swapping with what is there).
func move(box_from: int, slot_from: int, box_to: int, slot_to: int) -> void:
	swap(box_from, slot_from, box_to, slot_to)


func box_name(box: int) -> String:
	if box >= 0 and box < names.size() and not names[box].is_empty():
		return names[box]
	return str(TranslationServer.translate(NAME_KEY)).format({"number": box + 1})


func set_box_name(box: int, text: String) -> void:
	if _valid_box(box):
		names[box] = text.strip_edges()


func wallpaper(box: int) -> int:
	return wallpapers[box] if _valid_box(box) else 0


func set_wallpaper(box: int, index: int) -> void:
	if _valid_box(box):
		wallpapers[box] = posmod(index, WALLPAPER_COUNT)


func _valid_box(box: int) -> bool:
	return box >= 0 and box < boxes.size()


func _valid(box: int, slot: int) -> bool:
	return _valid_box(box) and slot >= 0 and slot < BOX_SIZE


func write() -> Dictionary:
	var list: Array = []
	for box: Array in boxes:
		var saved: Array = []
		for entry: Variant in box:
			if entry is TPokemon:
				saved.append((entry as TPokemon).to_dict())
			else:
				saved.append(null)
		list.append(saved)
	return {KEY_BOXES: list, KEY_NAMES: Array(names), KEY_WALLPAPERS: Array(wallpapers)}


func read(data: Dictionary) -> void:
	reset()
	var list: Variant = data.get(KEY_BOXES)
	if list is Array:
		for i: int in mini((list as Array).size(), BOX_COUNT):
			var saved: Variant = (list as Array)[i]
			if not saved is Array:
				continue
			for slot: int in mini((saved as Array).size(), BOX_SIZE):
				var entry: Variant = (saved as Array)[slot]
				if entry is Dictionary:
					boxes[i][slot] = TPokemon.from_dict(entry as Dictionary)
	var saved_names: Variant = data.get(KEY_NAMES)
	if saved_names is Array:
		for i: int in mini((saved_names as Array).size(), BOX_COUNT):
			names[i] = str((saved_names as Array)[i])
	var saved_walls: Variant = data.get(KEY_WALLPAPERS)
	if saved_walls is Array:
		for i: int in mini((saved_walls as Array).size(), BOX_COUNT):
			wallpapers[i] = posmod(int((saved_walls as Array)[i]), WALLPAPER_COUNT)


func summary() -> Dictionary:
	return {"count": count()}
