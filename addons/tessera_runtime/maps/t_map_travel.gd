class_name TMapTravel
extends CanvasLayer
## Takes the player from one map scene to another: the screen fades to black, the scene changes, the
## new map puts the player at the warp it was sent to, and the screen fades back in. It is the same for
## every map: a map asks for `travel` when its player uses a warp, and when a map starts it
## calls `take_arrival` to learn where its player comes in.
##
## The arrival is {`warp`: the name of the warp in the new map, `offset`: the cell of the warp the
## player stepped on, so a wide exit is left by the same column it was entered}. `origin` remembers the
## map and warp the player last left by, for warps that lead back where the player came from.
##
## Every map that starts in the tree reports how the player came in with [method enter]:
## `events().map_entered(map, entry)` lets systems react to arrivals (the place name banner, seasons)
## without the map knowing them.

signal arrived(map_path: String)

enum Entry { START, WARP, CONNECTION, CONTINUE }


class Events:
	extends RefCounted
	signal map_entered(map: TesseraMap, entry: int)

## pokeemerald's warp fade (`FadeScreen(FADE_TO_BLACK, 0)`): 16 levels, 2 a frame, 8 frames each way.
const FADE_SECONDS: float = 8.0 / 60.0
const LAYER: int = 100

static var arrival: Dictionary = {}
static var origin: Dictionary = {}
static var connection: Dictionary = {}
static var switching: bool = false
static var active: TMapTravel
static var change_scenes: bool = true
## The screen stays black until the music of the map left has faded out, when the new map has other
## music (`TMapMusic.fade_out_seconds`): pokebw2's map change waits for the field sound
## (`EventWaitFieldSound` in `EventMapChangeCore`, `event_mapchange.c`) after `FieldSnd_SetZoneBGM`.
## Off, the old music fades out over the new map before its own starts.
static var wait_for_music: bool = true
static var last_entry: int = Entry.START
static var _events: Events = Events.new()

var map_path: String = ""

var _shade: ColorRect


static func travel(from: Node, to_map: String, to_warp: StringName, p_offset: Vector2i = Vector2i.ZERO,
		from_warp: StringName = &"") -> TMapTravel:
	if active != null or to_map.is_empty() or not from.is_inside_tree():
		return null
	arrival = {"warp": to_warp, "offset": p_offset}
	var scene: Node = from.get_tree().current_scene
	origin = {"map": scene.scene_file_path, "warp": from_warp} if scene != null and from_warp != &"" else {}
	active = TMapTravel.new()
	active.map_path = to_map
	from.get_tree().root.add_child(active)
	return active


static func events() -> Events:
	return _events


## Called by a map that started in the tree, after its player is placed: emits `map_entered`.
static func enter(map: TesseraMap, entry: int) -> void:
	last_entry = entry
	_events.map_entered.emit(map, entry)


static func take_arrival() -> Dictionary:
	var out: Dictionary = arrival
	arrival = {}
	return out


## Walks into a connected map without a fade (see TMapNeighbors): the scene is swapped within this
## frame and the world view is handed over to the new map, so nothing on screen moves or blinks. The new
## map places its player from `connection` ({map, cell, facing}).
static func switch_now(from: Node, packed: PackedScene, p_ready: Node = null) -> Node:
	var tree: SceneTree = from.get_tree()
	var old: Node = tree.current_scene
	if (packed == null and p_ready == null) or old == null:
		return null
	var next: Node = p_ready
	if next == null:
		next = packed.instantiate()
		var stream: TMapStream = TMapStream.of(tree, false)
		if next is TesseraMap and stream != null and stream.has_view(packed.resource_path):
			TMapStream.strip(next as TesseraMap)
	switching = true
	tree.root.remove_child(old)
	tree.root.add_child(next)
	tree.current_scene = next
	switching = false
	old.queue_free()
	return next


static func take_connection(p_map_path: String) -> Dictionary:
	if connection.is_empty() or String(connection.get("map", "")) != p_map_path:
		return {}
	var out: Dictionary = connection
	connection = {}
	return out


static func is_traveling() -> bool:
	return active != null


static func cancel() -> void:
	arrival = {}
	origin = {}
	connection = {}
	TesseraNetwork.drop_carried()
	if active != null:
		active.queue_free()
		active = null


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_shade)
	_run()


func _run() -> void:
	var music_wait: bool = wait_for_music and change_scenes and TMapMusic.current() != null
	if music_wait:
		ResourceLoader.load_threaded_request(map_path)
	await _fade(1.0)
	if change_scenes:
		if music_wait:
			var music: AudioStream = await _music_of_next_map()
			if music != null and music != TMapMusic.current():
				await TMapMusic.fade_out()
		get_tree().change_scene_to_file(map_path)
		await get_tree().process_frame
		await get_tree().process_frame
	arrived.emit(map_path)
	await _fade(0.0)
	active = null
	queue_free()


## The music the map being travelled to will play (`TMapProperties.resolve_music`), or null.
func _music_of_next_map() -> AudioStream:
	while ResourceLoader.load_threaded_get_status(map_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	if ResourceLoader.load_threaded_get_status(map_path) != ResourceLoader.THREAD_LOAD_LOADED:
		return null
	var packed: PackedScene = ResourceLoader.load_threaded_get(map_path) as PackedScene
	if packed == null:
		return null
	var state: SceneState = packed.get_state()
	for index: int in state.get_node_property_count(0):
		if state.get_node_property_name(0, index) == &"properties":
			var props: TMapProperties = state.get_node_property_value(0, index) as TMapProperties
			return props.resolve_music() if props != null else null
	return null


func _fade(to: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_shade, "color:a", to, FADE_SECONDS)
	await tween.finished
