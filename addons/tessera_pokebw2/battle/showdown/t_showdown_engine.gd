class_name TShowdownEngine
extends TBattleBackend
## Pokémon Showdown's simulator behind `TBattleBackend`. SINGLES and DOUBLES are gen 9 custom games
## (`gen9customgame`, `gen9doublescustomgame`) with every mechanic; a Showdown format id is also
## accepted. Options: "names", "dynamax" (Dynamax in gen 9, default true), "mega_rayquaza" (adds
## `+Past`, default true) and "rules" (more Showdown rules for the format, as "!Team Preview").
## `warm_up()` compiles and loads the simulator; `release_caches()` frees the
## Dex caches when no battle runs.

const SINGLES_FORMAT: String = "gen9customgame"
const DOUBLES_FORMAT: String = "gen9doublescustomgame"
const SIDES: Array[String] = ["p1", "p2"]
const MEGA_RAYQUAZA_RULE: String = "+Past"

var showdown_format: String = ""
var requests: Dictionary[String, TBattleRequest] = {}

var _stream: PSBattleStream
var _queue: Array[String] = []
var _log_position: int = 0
var _running: bool = false
var _dynamax: bool = true
var _exact_hp: bool = false
var _ended_emitted: bool = false
var _closed_log: PackedStringArray = PackedStringArray()
var _player_sides: Dictionary[String, String] = {}
var _rqid: int = 0
## The winner's side id ("p1", "p2"); `winner` is the player's name, as in Showdown's `|win|` line.
var winner_side: String = ""

## Releases the Dex caches when the last open battle closes, so RAM goes back down between battles.
static var auto_release: bool = true
static var _lock: Mutex = Mutex.new()
static var _open: int = 0
static var _warming: bool = false


## The teams of `warm_up`'s battle: one turn, a hit that knocks out (Blastoise's Surf, which never
## misses, against a level 1 Rattata that only knows Tail Whip). One turn sets the simulator up as
## well as a long battle: Pikachu against Pikachu with only Thunder Shock, which Pikachu resists,
## took 9 turns and about 0.5 s on a desktop; one turn takes about 0.15 s, and the battle after
## either took the same 64 ms.
const WARM_UP_TEAMS: Array[String] = ["Blastoise\n- Surf", "Rattata\nLevel: 1\n- Tail Whip"]


## Plays a short battle, unseen, on the calling thread (the main thread, behind the loading screen:
## `TBw2WildBattle.warm_simulator`), so the first real battle does not stall.
##
## Why: the simulator (Pokémon Showdown in GDScript) sets itself up the first time it is used. Its
## classes run their `_static_init` (the Dex, the moves, items, abilities, formats, rules), the Dex
## reads its data and the battle code runs its first turn. Real battles run the simulator on their
## own thread (`TBattleSession`), and the first battle of a run, started cold there, stalled on that
## setup (commit a2473fb3). Doing it once here on the main thread leaves it ready: without the
## warm-up the first battle's simulation took 158 ms on a desktop, after it 64 ms.
##
## What it does not cover: each species and move is read (and a move's script compiled) the first
## time it appears, so a battle with new ones still takes about 10 ms more than the next one.
static func warm_up() -> void:
	_lock.lock()
	_warming = true
	var engine: TShowdownEngine = TShowdownEngine.new()
	var players: Dictionary[String, TShowdownRandomAI] = {"p1": TShowdownRandomAI.new("1,2,3,4"),
		"p2": TShowdownRandomAI.new("5,6,7,8")}
	var answer: Callable = func(side: String, battle_request: TBattleRequest) -> void:
		var choice: String = players[side].choose(battle_request)
		if not choice.is_empty():
			engine.choose(side, choice)
	engine.request.connect(answer)
	engine.start(SINGLES, {"p1": WARM_UP_TEAMS[0], "p2": WARM_UP_TEAMS[1]}, "1,1,1,1")
	engine.request.disconnect(answer)
	engine.close()
	_warming = false
	_lock.unlock()


## Releases the caches when the game closes (the root leaves the tree): the Dex is kept between
## battles on purpose (`warm_up`, and Pokémon data reads it), and its tables point at each other, so
## Godot would report them still in use at exit.
static func release_on_quit() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if not tree.root.tree_exiting.is_connected(release_caches):
		tree.root.tree_exiting.connect(release_caches)


static func release_caches() -> void:
	_lock.lock()
	_release_caches()
	_lock.unlock()


static func _release_caches() -> void:
	var dexes: Variant = PSDexMod.dexes
	if dexes is Dictionary:
		for dex: Variant in (dexes as Dictionary).values():
			if dex is PSModdedDex:
				_break_dex_cycles(dex as PSModdedDex)
	PSDexMod.dexes = {}
	PSDexMod.Dex = null
	PSDexBridge.release()
	BattleDex.clear_cache()
	BattleDexSchema.release()
	JS.release()


static func _break_dex_cycles(dex: PSModdedDex) -> void:
	for table: Object in [dex.formats, dex.abilities, dex.items, dex.moves, dex.species, dex.conditions, dex.natures,
			dex.types, dex.stats]:
		if table != null and "dex" in table:
			table.set("dex", null)
	dex.dataCache = JS.NULL


static func random_seed() -> String:
	return PSPRNG.generateSeed()


static func showdown_format_id(battle_format: String, mega_rayquaza: bool = true, rules: PackedStringArray = PackedStringArray()) -> String:
	var base: String = battle_format
	if battle_format == SINGLES:
		base = SINGLES_FORMAT
	elif battle_format == DOUBLES:
		base = DOUBLES_FORMAT
	var added: PackedStringArray = rules.duplicate()
	if mega_rayquaza:
		added.append(MEGA_RAYQUAZA_RULE)
	if added.is_empty():
		return base
	return base + ("," if base.contains("@@@") else "@@@") + ",".join(added)


static func pack_team(team: String) -> String:
	_ensure_dex()
	var text: String = team.strip_edges()
	if text.is_empty():
		push_error("TShowdownEngine: empty team")
		return ""
	if text.contains("|"):
		return text
	return JS.string(PSTeamsMod.Teams.pack(PSTeamsMod.Teams.call("import", text)))


static func _ensure_dex() -> void:
	if PSDexMod.Dex == null:
		PSDexMod._static_init()


## How many battles are open in this process (started and not closed).
static func open_battles() -> int:
	return _open


func start(battle_format: String, teams: Dictionary[String, String], seed_text: String = "", options: Dictionary = {}) -> void:
	_lock.lock()
	_start(battle_format, teams, seed_text, options)
	_lock.unlock()


func _start(battle_format: String, teams: Dictionary[String, String], seed_text: String, options: Dictionary) -> void:
	_open += 1
	_close()
	_ensure_dex()
	format = battle_format
	showdown_format = showdown_format_id(battle_format, bool(options.get("mega_rayquaza", true)), PackedStringArray(options.get("rules", PackedStringArray())))
	battle_seed = seed_text if not seed_text.is_empty() else random_seed()
	_dynamax = bool(options.get("dynamax", true))
	_exact_hp = bool(options.get("exact_hp", false))
	winner = ""
	winner_side = ""
	is_ended = false
	_ended_emitted = false
	requests.clear()
	_queue.clear()
	_log_position = 0
	_closed_log = PackedStringArray()
	_player_sides.clear()
	_rqid = 0
	_stream = PSBattleStream.new()
	_stream.message.connect(_on_message)
	var names: Dictionary = options.get("names", {})
	_queue.append(">start " + JS.json_stringify({"formatid": showdown_format, "seed": battle_seed}))
	for side: String in SIDES:
		var player_name: String = String(names.get(side, side.to_upper()))
		_player_sides[player_name] = side
		var player: Dictionary = {"name": player_name, "team": pack_team(teams.get(side, ""))}
		_queue.append(">player %s %s" % [side, JS.json_stringify(player)])
	_run()


func choose(side: String, choice: String) -> void:
	_lock.lock()
	if not is_ended and _stream != null:
		_queue.append(">%s %s" % [side, choice])
		_run()
	_lock.unlock()


func forfeit(side: String) -> void:
	_lock.lock()
	if not is_ended and _stream != null:
		_queue.append(">forcelose " + side)
		_run()
	_lock.unlock()


func undo(side: String) -> void:
	choose(side, "undo")


func is_waiting_for(side: String) -> bool:
	return requests.has(side) and not requests[side].is_wait() and not is_ended


func turn() -> int:
	return int(_stream.battle.turn) if _stream != null and _stream.battle != null else 0


func raw_log() -> PackedStringArray:
	return PackedStringArray(_stream.get_log()) if _stream != null else _closed_log


## Frees the simulator's battle (breaking its reference cycles); `raw_log()` stays readable. Called
## by itself when the battle ends.
func close() -> void:
	_lock.lock()
	_close()
	_lock.unlock()


func _close() -> void:
	if _stream == null:
		return
	var battle_log: PackedStringArray = PackedStringArray(_stream.get_log())
	if _stream.message.is_connected(_on_message):
		_stream.message.disconnect(_on_message)
	if _stream.battle != null:
		var battle: PSBattle = _stream.battle
		var owned: Array[Object] = _battle_objects(battle)
		battle.destroy()
		_stream.battle = null
		_clear_objects(owned)
	_stream = null
	_closed_log = battle_log
	requests.clear()
	_open -= 1
	if _open == 0 and auto_release and not _warming:
		release_caches()


static func _owned_by_battle(object: Object) -> bool:
	return object is PSBattle or object is PSSide or object is PSPokemon or object is PSBattleActions \
		or object is PSField or object is PSBattleQueue


static func _battle_objects(battle: PSBattle) -> Array[Object]:
	var owned: Dictionary[int, Object] = {}
	var pending: Array = [battle]
	while not pending.is_empty():
		var value: Variant = pending.pop_back()
		if value is Array:
			pending.append_array(value as Array)
		elif value is Dictionary:
			pending.append_array((value as Dictionary).values())
		elif value is Object and is_instance_valid(value) and _owned_by_battle(value as Object):
			var object: Object = value
			if owned.has(object.get_instance_id()):
				continue
			owned[object.get_instance_id()] = object
			for property: Dictionary in object.get_property_list():
				if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					pending.append(object.get(property["name"]))
	return owned.values()


static func _clear_objects(objects: Array[Object]) -> void:
	for object: Object in objects:
		for property: Dictionary in object.get_property_list():
			if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			match int(property["type"]):
				TYPE_NIL, TYPE_OBJECT:
					object.set(property["name"], null)
				TYPE_DICTIONARY:
					object.set(property["name"], {})
				TYPE_ARRAY:
					object.set(property["name"], [])


func _run() -> void:
	if _running or _stream == null:
		return
	_running = true
	while not _queue.is_empty() and _stream != null:
		var input: String = _queue.pop_front()
		_stream.write(input)
		if input.begins_with(">start ") and _stream.battle != null and not _exact_hp:
			_stream.battle.reportExactHP = false
		if input.begins_with(">player p2 "):
			_apply_options()
	_running = false
	if is_ended:
		_queue.clear()
		close()


func _apply_options() -> void:
	if not _dynamax or _stream.battle == null:
		return
	for side_id: String in SIDES:
		var side: PSSide = _stream.battle.getSide(side_id)
		side.dynamaxUsed = false
		side._dyn["canDynamaxNow"] = func() -> bool: return not side.dynamaxUsed


func _on_message(type: String, data: String) -> void:
	match type:
		"update":
			_flush_log()
		"sideupdate":
			var parts: Array = PSUtils.splitFirst(data, "\n")
			var side: String = parts[0]
			for line: String in String(parts[1]).split("\n"):
				if line.begins_with("|request|"):
					var parsed: Variant = JS.json_parse(line.substr(9))
					if parsed is Dictionary:
						_rqid += 1
						(parsed as Dictionary)["rqid"] = _rqid
						var battle_request: TBattleRequest = TBattleRequest.from_dict(side, parsed as Dictionary)
						requests[side] = battle_request
						request.emit(side, battle_request)
				elif line.begins_with("|error|"):
					choice_rejected.emit(side, line.substr(7))


func _flush_log() -> void:
	var lines: Array = _stream.get_log()
	if lines.size() <= _log_position:
		return
	var events: Array[TBattleEvent] = []
	var i: int = _log_position
	while i < lines.size():
		var text: String = String(lines[i])
		if text.begins_with("|split|") and i + 2 < lines.size():
			var secret: TBattleEvent = TBattleEvent.parse(String(lines[i + 1]))
			secret.private_side = text.substr(7)
			secret.public_event = TBattleEvent.parse(String(lines[i + 2]))
			events.append(secret)
			i += 3
			continue
		var event: TBattleEvent = TBattleEvent.parse(text)
		events.append(event)
		if event.type == "win":
			winner = event.arg(0)
			winner_side = _player_sides.get(winner, "")
			is_ended = true
		elif event.type == "tie":
			is_ended = true
		i += 1
	_log_position = lines.size()
	update.emit(events)
	if is_ended and not _ended_emitted:
		_ended_emitted = true
		requests.clear()
		ended.emit(winner)
