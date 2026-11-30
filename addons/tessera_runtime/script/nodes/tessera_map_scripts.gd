class_name TesseraMapScripts
extends Node
## Runs the event scripts (.pks) of a TesseraMap. Put it anywhere under the map and give it the
## map's script file; a map whose events name their files in full gets one by itself. It starts
## the script of a `TesseraEvent` when the player talks to its character, the script of a
## `TesseraScriptTrigger` when the player steps on it, and the map scripts of the file when the
## map starts (MAP_SCRIPT_ON_TRANSITION, MAP_SCRIPT_ON_LOAD) and on every frame the player is free
## (MAP_SCRIPT_ON_FRAME_TABLE). The player stays locked while a script runs.

signal script_started(context: TScriptContext)
signal script_finished(context: TScriptContext)

const META: StringName = &"tessera_map_scripts"
const FADE_LAYER: int = 50
const SILENT_DB: float = -60.0
const MUSIC_NODE: String = "TesseraMapMusic"
const ON_TRANSITION: String = "MAP_SCRIPT_ON_TRANSITION"
const ON_LOAD: String = "MAP_SCRIPT_ON_LOAD"
const ON_FRAME_TABLE: String = "MAP_SCRIPT_ON_FRAME_TABLE"

## The .pks file with the scripts of this map. Events name their script by its label in it.
@export_file("*.pks") var script_file: String = ""
## Label of the `mapscripts` block to use. Empty uses the first one of the file.
@export var map_scripts_label: String = ""

var map: TesseraMap = null
var contexts: Array[TScriptContext] = []
var saved_music: AudioStream = null

var _events: Dictionary[TesseraActor, TesseraEvent] = {}
var _removed: Array[TesseraActor] = []
## Characters taken away while online that stay in the shared world as ghosts, with their solidity.
var _ghosts: Dictionary[TesseraActor, bool] = {}
var _triggers: Array[TesseraScriptTrigger] = []
var _frame_table: Array[PackedStringArray] = []
var _started: bool = false
var _sound_player: AudioStreamPlayer = null
var _fanfare_player: AudioStreamPlayer = null
var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _music_volume: float = 0.0
var _music_faded: bool = false


## The scripts node of `map`. With `create`, a map without one gets one.
static func of(target_map: TesseraMap, create: bool = false) -> TesseraMapScripts:
	if target_map == null:
		return null
	if target_map.has_meta(META):
		var known: TesseraMapScripts = target_map.get_meta(META) as TesseraMapScripts
		if known != null and is_instance_valid(known):
			return known
	for node: Node in target_map.find_children("*", "TesseraMapScripts", true, false):
		target_map.set_meta(META, node)
		return node as TesseraMapScripts
	if not create:
		return null
	var made: TesseraMapScripts = TesseraMapScripts.new()
	made.name = &"MapScripts"
	target_map.set_meta(META, made)
	target_map.add_child.call_deferred(made)
	return made


static func map_of(node: Node) -> TesseraMap:
	var parent: Node = node.get_parent()
	while parent != null:
		if parent is TesseraMap:
			return parent as TesseraMap
		parent = parent.get_parent()
	return null


func _enter_tree() -> void:
	map = map_of(self)
	if map != null and not map.has_meta(META):
		map.set_meta(META, self)


func _ready() -> void:
	if map == null:
		return
	if map.world != null:
		_start()
	else:
		map.map_ready.connect(_start, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	for context: TScriptContext in contexts:
		context.dispose()
	contexts.clear()
	if map != null and is_instance_valid(map) and map.has_meta(META) and map.get_meta(META) == self:
		map.remove_meta(META)


func _start() -> void:
	if _started or map == null or map.world == null:
		return
	_started = true
	TScript.ensure()
	TScript.clear_temp()
	for node: Node in map.find_children("*", "TesseraEvent", true, false):
		var event: TesseraEvent = node as TesseraEvent
		var actor_node: TesseraActor = event.get_parent() as TesseraActor
		if actor_node == null or map_of(event) != map:
			continue
		_events[actor_node] = event
		if not event.event_flag.is_empty() and TScript.get_flag(event.event_flag):
			remove_object(actor_node, false)
	for node: Node in map.find_children("*", "TesseraScriptTrigger", true, false):
		if map_of(node) == map:
			_triggers.append(node as TesseraScriptTrigger)
	map.actor_interacted.connect(_on_interacted)
	map.talks.started.connect(_on_talk_started)
	map.world.step_finished.connect(_on_step_finished)
	_run_map_scripts()


func program() -> TPksProgram:
	if script_file.is_empty():
		return null
	var loaded: TPksProgram = TScript.load_program(script_file)
	return loaded if loaded.error.is_empty() else null


func is_running() -> bool:
	return not contexts.is_empty()


func local_player() -> TesseraPlayer:
	if map == null:
		return null
	for player: TesseraPlayer in map.get_players():
		if player.player_controller != null:
			return player
	return null


func event_of(node: TesseraActor) -> TesseraEvent:
	return _events.get(node)


## Gives the map a character's event after the map started (a character added while playing).
func add_event(event: TesseraEvent) -> void:
	var actor_node: TesseraActor = event.get_parent() as TesseraActor
	if _started and actor_node != null and map_of(event) == map:
		_events[actor_node] = event


## Runs a script named as an event names it: a label of the map's file, or "res://file.pks:Label".
func run(script_label: String, target: TesseraActor = null, talk: TTalkSession = null) -> TScriptContext:
	var label: String = script_label.strip_edges()
	var cut: int = label.rfind(":")
	var scheme: int = label.find("://")
	if scheme > 0 and cut > scheme + 2:
		return run_file(label.substr(0, cut), label.substr(cut + 1), target, talk)
	if script_file.is_empty():
		push_warning("TesseraMapScripts: the map has no script file for the label '%s'" % label)
		return null
	return run_file(script_file, label, target, talk)


func run_file(path: String, label: String, target: TesseraActor = null, talk: TTalkSession = null) -> TScriptContext:
	var loaded: TPksProgram = TScript.load_program(path)
	if not loaded.error.is_empty():
		return null
	if not loaded.has_label(label):
		push_warning("TesseraMapScripts: there is no label '%s' in %s" % [label, path])
		return null
	return run_program(loaded, label, target, talk)


func run_program(loaded: TPksProgram, label: String, target: TesseraActor = null, talk: TTalkSession = null) -> TScriptContext:
	var context: TScriptContext = TScriptContext.new(self, loaded, label, target, talk)
	context.lock_player()
	contexts.append(context)
	script_started.emit(context)
	return context


## Runs a script at once, without waits (the map scripts that run when the map starts).
func run_immediate(loaded: TPksProgram, label: String) -> TScriptContext:
	var context: TScriptContext = TScriptContext.new(self, loaded, label)
	context.run_immediate()
	return context


## The message of an event without a script: its character says it (`msgbox` with MSGBOX_NPC).
func say(text: String, target: TesseraActor = null, talk: TTalkSession = null) -> TScriptContext:
	var quoted: String = text.replace("\\", "\\\\").replace("\"", "\\\"").replace("\r", "").replace("\n", "\\n")
	var loaded: TPksProgram = TPksProgram.new()
	loaded.path = "message"
	loaded.load_inc("Message::\n\tmsgbox Message_Text, MSGBOX_NPC\n\tend\nMessage_Text:\n\t.string \"%s$\"\n" % quoted)
	return run_program(loaded, "Message", target, talk)


func tick() -> void:
	var index: int = 0
	while index < contexts.size():
		var context: TScriptContext = contexts[index]
		if context.done:
			context.dispose()
			contexts.remove_at(index)
			script_finished.emit(context)
			continue
		context.tick()
		index += 1
	if contexts.is_empty():
		_check_frame_table()


func _physics_process(_delta: float) -> void:
	if map != null and _started and map.auto_tick:
		tick()


## A character by local id, actor id, OBJ_EVENT_ID_PLAYER or node name.
func find_object(id: Variant, context: TScriptContext = null) -> TesseraActor:
	if map == null:
		return null
	if id is int:
		var number: int = id
		if number == TScript.PLAYER_ID:
			return context.player() if context != null else local_player()
		if number <= 0:
			return null
		for node: TesseraActor in _events:
			if is_instance_valid(node) and _events[node].local_id == number and not _removed.has(node):
				return node
		for actor: TActor in map.world.get_actors():
			var node: TesseraActor = map.node_for_actor(actor)
			if node != null and node.actor_id == number and not (node is TesseraPlayer):
				return node
		return null
	var wanted: String = str(id)
	if wanted.is_empty():
		return null
	for actor: TActor in map.world.get_actors():
		var node: TesseraActor = map.node_for_actor(actor)
		if node != null and String(node.name) == wanted:
			return node
	return null


## Takes a character off the map. With `set_flag`, its event flag is set so it stays away. Event
## flags belong to each player's save. When each player plays their own game
## (`TesseraNetwork.separate_games`) the characters are this game's own and it simply leaves. In a
## shared world (that setting off) a character taken away (an item picked up) is only gone for this
## player: it stays there, unseen, not solid and no longer talked to here, so the other players
## still see it and the host still lets them talk to it.
func remove_object(node: TesseraActor, set_flag: bool) -> void:
	if node == null or _removed.has(node):
		return
	var event: TesseraEvent = _events.get(node)
	if set_flag and event != null and not event.event_flag.is_empty():
		TScript.set_flag(event.event_flag, true)
	node.visible = false
	_removed.append(node)
	if _shared_world() and node.actor != null:
		_ghosts[node] = node.actor.solid
		node.actor.solid = false
		return
	map.unregister_actor_node(node)


## Whether the map's characters are shared with other players (a multiplayer session that is not
## `separate_games`).
func _shared_world() -> bool:
	if map == null:
		return false
	for found: Node in map.find_children("*", "TesseraNetwork", true, false):
		var network: TesseraNetwork = found as TesseraNetwork
		if network != null and network.is_online() and not network.separate_games:
			return true
	return false


## Brings back a character that was taken off the map (or never came out because of its flag).
func add_object(local_id: int) -> void:
	for node: TesseraActor in _removed:
		var event: TesseraEvent = _events.get(node)
		var matches: bool = (event != null and event.local_id == local_id) or node.actor_id == local_id
		if is_instance_valid(node) and matches:
			_removed.erase(node)
			node.visible = true
			if _ghosts.has(node):
				node.actor.solid = _ghosts[node]
				_ghosts.erase(node)
			else:
				map.register_actor_node(node)
			return


func play_sound(stream: AudioStream) -> void:
	if _sound_player == null:
		_sound_player = _make_player()
	_sound_player.stream = stream
	_sound_player.play()


func sound_playing() -> bool:
	return _sound_player != null and _sound_player.playing


## Plays a fanfare with the music paused until it ends.
func play_fanfare(stream: AudioStream) -> void:
	if _fanfare_player == null:
		_fanfare_player = _make_player()
		_fanfare_player.finished.connect(_resume_music)
	var music: AudioStreamPlayer = music_player()
	if music != null and music.playing:
		music.stream_paused = true
	_fanfare_player.stream = stream
	_fanfare_player.play()


func fanfare_playing() -> bool:
	return _fanfare_player != null and _fanfare_player.playing


func music_player() -> AudioStreamPlayer:
	return get_tree().root.get_node_or_null(MUSIC_NODE) as AudioStreamPlayer if is_inside_tree() else null


## Goes back to the music of the map, or to silence when the map has none.
func play_map_music() -> void:
	_music_faded = false
	if map.get_properties().resolve_music() != null:
		TMapMusic.play_for(map)
	else:
		TMapMusic.stop()


## Fades the music out (`back` false) or back in. Returns the tween, null when nothing plays.
func fade_music(back: bool, seconds: float) -> Tween:
	var music: AudioStreamPlayer = music_player()
	if music == null or back != _music_faded:
		return null
	if not back:
		_music_volume = music.volume_db
	_music_faded = not back
	var tween: Tween = create_tween()
	tween.tween_property(music, "volume_db", _music_volume if back else SILENT_DB, seconds)
	return tween


## Fades the screen to `color` (`covered`) or back from it. Returns the tween.
func fade_screen(color: Color, covered: bool, seconds: float) -> Tween:
	if _fade_layer == null:
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = FADE_LAYER
		_fade_rect = ColorRect.new()
		_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_rect.color = Color(color, 0.0)
		_fade_layer.add_child(_fade_rect)
		add_child(_fade_layer)
	_fade_rect.color = Color(color, 0.0 if covered else 1.0)
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", 1.0 if covered else 0.0, seconds)
	return tween


func screen_fade() -> float:
	return _fade_rect.color.a if _fade_rect != null else 0.0


func _make_player() -> AudioStreamPlayer:
	var made: AudioStreamPlayer = AudioStreamPlayer.new()
	if AudioServer.get_bus_index(TAudio.SFX) >= 0:
		made.bus = TAudio.SFX
	add_child(made)
	return made


func _resume_music() -> void:
	var music: AudioStreamPlayer = music_player()
	if music != null:
		music.stream_paused = false


func _run_map_scripts() -> void:
	_frame_table.clear()
	var loaded: TPksProgram = program()
	if loaded == null:
		return
	var label: String = map_scripts_label
	if label.is_empty() and not loaded.mapscripts_labels.is_empty():
		label = loaded.mapscripts_labels[0]
	if label.is_empty():
		return
	for entry: PackedStringArray in loaded.map_scripts(label):
		if entry[0] == ON_TRANSITION or entry[0] == ON_LOAD:
			run_immediate(loaded, entry[1])
		elif entry[0] == ON_FRAME_TABLE:
			_frame_table.append_array(loaded.map_script_table(entry[1]))


func _check_frame_table() -> void:
	if _frame_table.is_empty() or TMapTravel.is_traveling() or TGameScreens.any_open():
		return
	var player: TesseraPlayer = local_player()
	if player == null or player.player_controller.is_locked():
		return
	var loaded: TPksProgram = program()
	if loaded == null:
		return
	for row: PackedStringArray in _frame_table:
		if TScript.value(row[0]) == TScript.value(row[1]):
			run_program(loaded, row[2])
			return


func _on_interacted(actor_node: TesseraActor, target_node: TesseraActor, _cell: Vector2i) -> void:
	var player: TesseraPlayer = actor_node as TesseraPlayer
	if player == null or target_node == null or player.player_controller == null or is_running() or _removed.has(target_node):
		return
	var event: TesseraEvent = _events.get(target_node)
	if event != null and event.has_script():
		map.begin_talk(player.actor, target_node.actor)


func _on_talk_started(session: TTalkSession) -> void:
	if session.peer != 0 or is_running():
		return
	var target_node: TesseraActor = map.node_for_actor(session.target)
	var event: TesseraEvent = _events.get(target_node)
	if event == null or not event.has_script():
		return
	TScript.set_var("VAR_LAST_TALKED", event.local_id)
	TScript.set_var("VAR_FACING", session.talker.facing)
	var context: TScriptContext = null
	if not event.script_label.is_empty():
		context = run(event.script_label, target_node, session)
	else:
		context = say(event.message, target_node, session)
	if context == null:
		map.end_talk(session)


func _on_step_finished(actor: TActor) -> void:
	if is_running() or _triggers.is_empty() or TMapTravel.is_traveling():
		return
	var player: TesseraPlayer = local_player()
	if player == null or player.actor != actor or player.player_controller.is_locked():
		return
	for trigger: TesseraScriptTrigger in _triggers:
		if is_instance_valid(trigger) and trigger.covers(map, actor.cell) and trigger.can_trigger():
			run(trigger.script_label)
			return
