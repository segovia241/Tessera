class_name TBw2Preload
extends RefCounted
## Loads, on loader threads and before they are needed, the battle Dex's files of the Pokémon a place
## may bring: each species (with its abilities and types) and then the moves it knows at its level.
## Loading one costs little; what costs is compiling the scripts of its abilities and moves the first
## time (measured on the desktop: about 12–35 ms a species, 13–16 ms a move with code of its own, 1.4 ms
## one without), and both making the Pokémon (`TPokemon.create`) and the battle simulator
## (`PSDeferredHandler`, through `BattleDex._fetch`) read those same files. Done here, that cost leaves
## the moment the encounter or the battle starts. `TBw2Encounters` asks for a map's wild Pokémon,
## trainers and the party when the player arrives (`for_map`).

## Whether preloading is on (the measurements turn it off to compare).
static var enabled: bool = true

static var _species: Dictionary[String, int] = {}
static var _moves: Dictionary[String, bool] = {}
static var _kept: Array[Resource] = []
static var _ticking: bool = false


## Starts loading `entries` ([species name, level] each) and the moves each knows at that level.
static func species(entries: Array) -> void:
	if not enabled:
		return
	for entry: Variant in entries:
		var shown: String = str((entry as Array)[0])
		var level: int = int((entry as Array)[1])
		var path: String = BattleDex.entry_path("species", BattleUtils.to_id(shown))
		if not ResourceLoader.exists(path):
			continue
		if ResourceLoader.has_cached(path):
			_moves_of(ResourceLoader.load(path) as BattleSpecies, level)
			continue
		if _species.has(path):
			_species[path] = maxi(_species[path], level)
			continue
		if ResourceLoader.load_threaded_request(path, "", true) == OK:
			_species[path] = level
	_tick_on()


## What a map may bring: the wild Pokémon of its table (at their highest level), the teams of the
## trainers on it and the party.
static func for_map(map: TesseraMap) -> void:
	if not enabled or map == null:
		return
	var entries: Array = []
	var table: TBw2EncounterTable = TBw2Encounters.table_for(map)
	if table != null:
		for slots: Array[TBw2EncounterSlot] in [table.grass, table.dark_grass, table.shaking_grass, table.surf, table.rippling_surf,
				table.fishing, table.rippling_fishing, table.old_rod, table.good_rod, table.super_rod]:
			for slot: TBw2EncounterSlot in slots:
				if slot != null and not slot.species.is_empty():
					entries.append([slot.species, slot.max_level])
	for node: Node in map.find_children("Pokemon", "TBw2FieldEvent", true, false):
		var event: TBw2FieldEvent = node as TBw2FieldEvent
		if event.kind != TBw2FieldEvent.Kind.TRAINER:
			continue
		if not event.trainer_id.is_empty():
			for member: Variant in TBw2Trainers.data_of(event.trainer_id).get("party", []):
				entries.append([str((member as Dictionary).get("species", "")), int((member as Dictionary).get("level", 5))])
		for line: String in event.party:
			var parts: PackedStringArray = line.strip_edges().rsplit(" ", true, 1)
			entries.append([parts[0], parts[1].to_int() if parts.size() > 1 and parts[1].is_valid_int() else 5])
	var party: TParty = TParty.current()
	if party != null:
		for member: TPokemon in party.members:
			entries.append([member.species, member.level])
	species(entries)


## Whether nothing is being loaded.
static func is_idle() -> bool:
	return _species.is_empty() and _moves.is_empty()


## Lets go of what was loaded (the cache keeps it only while it is held).
static func release() -> void:
	_kept.clear()


static func _moves_of(entry: BattleSpecies, level: int) -> void:
	if entry == null:
		return
	for move: String in TPokemon.level_up_moves(entry, level):
		var path: String = BattleDex.entry_path("moves", move)
		if _moves.has(path) or ResourceLoader.has_cached(path) or not ResourceLoader.exists(path):
			continue
		if ResourceLoader.load_threaded_request(path, "", true) == OK:
			_moves[path] = true


static func _tick_on() -> void:
	if _ticking or is_idle():
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_ticking = true
	tree.process_frame.connect(_tick)


static func _tick() -> void:
	for path: String in _species.keys():
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var level: int = _species[path]
		_species.erase(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var loaded: BattleSpecies = ResourceLoader.load_threaded_get(path) as BattleSpecies
			_kept.append(loaded)
			_moves_of(loaded, level)
	for path: String in _moves.keys():
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_moves.erase(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_kept.append(ResourceLoader.load_threaded_get(path))
	if is_idle():
		_ticking = false
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree != null and tree.process_frame.is_connected(_tick):
			tree.process_frame.disconnect(_tick)
