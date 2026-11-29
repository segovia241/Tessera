class_name TPlaceName
extends RefCounted
## Decides when the place name banner shows and shows it over the map ([TMapOverlay]). On every
## map arrival ([method TMapTravel.events]) it compares the map's place name key with the previous
## map's, as B2W2's `IsLocNameIdxChanged`: a different name shows the banner when the map's
## properties allow it ([method TMapProperties.place_name_allowed]); continuing a saved game shows
## it even with the same name. The banner is the scene of the screen id `place_name` (the plain one
## of the runtime, replaced by a module's or by the project setting `tessera/screens/place_name`), or
## the map's own [member TMapProperties.place_name_scene]. While something holds it ([method hold]:
## the warp fade, the season banner) the request waits and shows on the last release.

const SCREEN_ID: StringName = &"place_name"
const SCENE: String = "res://addons/tessera_runtime/screens/place_name/place_name_popup.tscn"

## Key of the previous map's place name.
static var last_key: StringName = &""
static var _popup: TPlaceNamePopup
static var _popup_scene: String = ""
static var _holds: Array[int] = []
static var _pending: Dictionary = {}
static var _tree: SceneTree


## Connected to [signal TMapTravel.Events.map_entered] by the runtime's boot.
static func on_map_entered(map: TesseraMap, entry: int) -> void:
	var props: TMapProperties = map.get_properties()
	var key: StringName = props.place_name_key
	var previous: StringName = last_key
	last_key = key
	if entry == TMapTravel.Entry.WARP and is_instance_valid(_popup) and _popup.is_showing():
		# A warp leaves the map the banner belonged to (pokeemerald hides it as the player acts:
		# `HideMapNamePopUpWindow`), so entering a house or a Pokémon Center does not keep the town's.
		_popup.hide_now()
	var continuing: bool = entry == TMapTravel.Entry.CONTINUE
	if not props.place_name_allowed(continuing):
		return
	if not continuing and key == previous:
		return
	_tree = map.get_tree()
	var scene: String = props.place_name_scene.resource_path if props.place_name_scene != null else ""
	_pending = {"text": props.place_name(), "icon": props.place_icon, "scene": scene,
		"info": {"map": map.scene_path(), "kind": props.kind, "entry": entry}}
	if TMapTravel.is_traveling() and not is_held_by(TMapTravel.active):
		hold(TMapTravel.active)
		TMapTravel.active.tree_exiting.connect(release.bind(TMapTravel.active), CONNECT_ONE_SHOT)
	if not _tree.process_frame.is_connected(_flush):
		_tree.process_frame.connect(_flush, CONNECT_ONE_SHOT)


## Shows `text` now (or when nothing holds the banner any more), whatever the previous place was.
static func show_text(tree: SceneTree, text: String, icon: Texture2D = null, info: Dictionary = {}, scene: String = "") -> void:
	_tree = tree
	_pending = {"text": text, "icon": icon, "scene": scene, "info": info}
	_flush()


## Keeps requests waiting until `owner` releases it.
static func hold(owner: Object) -> void:
	var id: int = owner.get_instance_id()
	if not _holds.has(id):
		_holds.append(id)


## Lets the requests wait no more for `owner`. The banner shows on the next idle moment, never inside
## the call: owners release from tree notifications (the warp fade's `tree_exiting`), when the root
## refuses new children.
static func release(owner: Object) -> void:
	_holds.erase(owner.get_instance_id())
	_flush.call_deferred()


static func is_held() -> bool:
	return not _holds.is_empty()


static func is_held_by(owner: Object) -> bool:
	return owner != null and _holds.has(owner.get_instance_id())


static func has_pending() -> bool:
	return not _pending.is_empty()


## The banner on screen, null before the first one.
static func popup() -> TPlaceNamePopup:
	return _popup if is_instance_valid(_popup) else null


## Forgets the previous place, pending requests and holds, and frees the banner (tests, new game).
static func reset() -> void:
	last_key = &""
	_pending = {}
	_holds.clear()
	if is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null
	_popup_scene = ""


static func _flush() -> void:
	if _pending.is_empty() or is_held() or _tree == null:
		return
	var request: Dictionary = _pending
	_pending = {}
	var scene: String = String(request.get("scene", ""))
	if scene.is_empty():
		scene = TGameScreens.scene_path(SCREEN_ID)
	if scene.is_empty():
		scene = SCENE
	var p: TPlaceNamePopup = _ensure_popup(scene)
	if p != null:
		p.show_place(String(request.get("text", "")), request.get("icon") as Texture2D, request.get("info", {}) as Dictionary)


static func _ensure_popup(scene: String) -> TPlaceNamePopup:
	if is_instance_valid(_popup) and _popup_scene == scene and _popup.is_inside_tree():
		return _popup
	if is_instance_valid(_popup):
		_popup.queue_free()
	_popup = null
	var packed: PackedScene = load(scene) as PackedScene
	if packed == null:
		push_error("TPlaceName: cannot load %s" % scene)
		return null
	_popup = packed.instantiate() as TPlaceNamePopup
	if _popup == null:
		push_error("TPlaceName: %s is not a TPlaceNamePopup" % scene)
		return null
	_popup_scene = scene
	TMapOverlay.viewport(_tree, TMapOverlay.PLACE_NAME_LAYER).add_child(_popup)
	return _popup
