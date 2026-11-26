class_name TFieldPose
extends RefCounted
## Plays a [TPose] on a character and shows a picture over its head: the generic parts of a field
## move or an item use. `await TFieldPose.play(node, pose)` steps through the pose's frames on
## physics ticks and returns once the last frame has shown its ticks, holding it; `end(node)` brings
## the walking frames back. `show_overhead(node, texture)` raises a picture (an item icon) over the
## head until `hide_overhead`. Modules register their poses by name (`register`): `FIELD_MOVE` (a
## Pokémon's move used on the map) and `ITEM_USE` (an item held up when it is found or obtained,
## played by `finditem` and `giveitem` through `start_item`).

const FIELD_MOVE: StringName = &"field_move"
const ITEM_USE: StringName = &"item_use"
const OVERHEAD_START: int = 34
const OVERHEAD_RISE: int = 10
const OVERHEAD_RISE_TICKS: int = 15

## Ticks between `start_item` and the first frame of the pose when the caller gives no delay.
static var item_delay_ticks: int = 8
## Whether `start_item` raises the item's icon over the head.
static var item_icon: bool = true

static var _playing: Dictionary[int, int] = {}
static var _poses: Dictionary[StringName, TPose] = {}
static var _starting: Dictionary[int, bool] = {}


static func register(pose_name: StringName, pose: TPose) -> void:
	if pose == null:
		_poses.erase(pose_name)
	else:
		_poses[pose_name] = pose


static func unregister(pose_name: StringName) -> void:
	_poses.erase(pose_name)


## The pose registered as `pose_name`, or null.
static func named(pose_name: StringName) -> TPose:
	return _poses.get(pose_name) as TPose


static func pose_names() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_poses.keys())
	return out


## Whether `node` can play the pose registered as `pose_name`: it is registered and the node has its
## sheet.
static func can_play(node: TesseraActor, pose_name: StringName) -> bool:
	return node != null and sheet_for(node, named(pose_name)) != null


## The sheet `pose` draws on `node`: the pose's own, else the one beside the node's sheet, else null.
static func sheet_for(node: TesseraActor, pose: TPose) -> Texture2D:
	if pose == null:
		return null
	if pose.sheet != null:
		return pose.sheet
	if node == null or pose.suffix.is_empty():
		return null
	return sheet_beside(node.sheet, pose.suffix)


## The sheet named like `texture` plus `suffix` next to it, or null.
static func sheet_beside(texture: Texture2D, suffix: String) -> Texture2D:
	if texture == null or texture.resource_path.is_empty() or not texture.resource_path.begins_with("res://"):
		return null
	var path: String = texture.resource_path
	var candidate: String = path.get_basename() + suffix + "." + path.get_extension()
	if not ResourceLoader.exists(candidate, "Texture2D"):
		return null
	return load(candidate) as Texture2D


## Plays `pose` on `node` and returns once its last frame has stayed its ticks (held until `end`). False when the
## node has no sheet for it (nothing is drawn differently) or it was ended or replaced meanwhile.
static func play(node: TesseraActor, pose: TPose) -> bool:
	var texture: Texture2D = sheet_for(node, pose)
	if texture == null or pose.frames.is_empty() or not node.is_inside_tree():
		return false
	var id: int = node.get_instance_id()
	var run: int = int(_playing.get(id, 0)) + 1
	_playing[id] = run
	var tree: SceneTree = node.get_tree()
	for i: int in pose.frames.size():
		node.set_pose_frame(texture, pose.frames[i], pose.frame_size, pose.lift_at(i))
		if i == pose.frames.size() - 1:
			break
		for t: int in pose.ticks_at(i):
			await tree.physics_frame
			if not is_instance_valid(node) or int(_playing.get(id, 0)) != run or node.pose_texture() != texture:
				return false
	for t: int in pose.ticks_at(pose.frames.size() - 1):
		await tree.physics_frame
		if not is_instance_valid(node) or int(_playing.get(id, 0)) != run:
			return false
	return node.pose_texture() == texture


## Ends any pose on `node`: it draws its walking frames again.
static func end(node: TesseraActor) -> void:
	if node == null or not is_instance_valid(node):
		return
	_playing.erase(node.get_instance_id())
	node.clear_pose()


static func is_posing(node: TesseraActor) -> bool:
	return node != null and is_instance_valid(node) and node.is_posing()


## Raises `texture` over the head of `node` (an item held up) and keeps it there until `hide_overhead`.
static func show_overhead(node: TesseraActor, texture: Texture2D, start: int = OVERHEAD_START,
		rise: int = OVERHEAD_RISE, rise_ticks: int = OVERHEAD_RISE_TICKS) -> void:
	if node != null and texture != null:
		node.show_overhead(texture, start, rise, rise_ticks)


static func hide_overhead(node: TesseraActor) -> void:
	if node != null and is_instance_valid(node):
		node.clear_overhead()


## Starts the `ITEM_USE` pose on `node` after `delay_ticks` (negative: `item_delay_ticks`), with
## `icon` raised over its head (when `item_icon`), without waiting. Not on the water (B2W2 checks the
## walking form). False when it does not play.
static func start_item(node: TesseraActor, icon: Texture2D, delay_ticks: int = -1) -> bool:
	if node == null or not node.is_inside_tree() or not can_play(node, ITEM_USE):
		return false
	if node.actor != null and node.actor.swimming:
		return false
	_item_sequence(node, icon, item_delay_ticks if delay_ticks < 0 else delay_ticks)
	return true


## Ends the item pose and hides the icon.
static func end_item(node: TesseraActor) -> void:
	if not is_instance_valid(node):
		return
	_starting.erase(node.get_instance_id())
	end(node)
	hide_overhead(node)


## True from `start_item` until the pose holds its last frame (B2W2 waits for it before ending it).
static func is_item_starting(node: TesseraActor) -> bool:
	return node != null and _starting.has(node.get_instance_id())


static func _item_sequence(node: TesseraActor, icon: Texture2D, delay_ticks: int) -> void:
	var id: int = node.get_instance_id()
	var run: int = int(_playing.get(id, 0)) + 1
	_playing[id] = run
	_starting[id] = true
	var tree: SceneTree = node.get_tree()
	for t: int in delay_ticks:
		await tree.physics_frame
		if not is_instance_valid(node) or int(_playing.get(id, 0)) != run:
			_starting.erase(id)
			return
	if item_icon:
		show_overhead(node, icon)
	await play(node, named(ITEM_USE))
	_starting.erase(id)
