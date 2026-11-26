class_name TFieldPoseScript
extends RefCounted
## Script commands for the player's field poses ([TFieldPose]): `playerpose(NAME)` plays the pose
## registered as NAME (`field_move`, `item_use`) and waits until it holds its last frame;
## `itemuseanim(ITEM)` holds the item up with its icon over the head and waits the same way;
## `playerposeend` brings the walking frames back and hides the icon. A pose the player has no sheet
## for is skipped without an error.


static func register() -> void:
	TScript.register("playerpose", player_pose)
	TScript.register("itemuseanim", item_use_anim)
	TScript.register("playerposeend", player_pose_end)


static func player_pose(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var pose_name: StringName = StringName(TScriptCommands.arg(a, 0))
	var pose: TPose = TFieldPose.named(pose_name)
	if pose == null:
		ctx.fail("there is no pose '%s' (TFieldPose.register)" % pose_name)
		return null
	var node: TesseraPlayer = ctx.player()
	if node == null or ctx.immediate or not TFieldPose.can_play(node, pose_name):
		return null
	var state: Array[bool] = [false]
	_play(node, pose, state)
	return func() -> bool: return state[0]


static func item_use_anim(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var id: StringName = TItemScript.item_of(ctx, TScriptCommands.arg(a, 0))
	var item: TItem = TItems.item(id) if id != &"" else null
	var node: TesseraPlayer = ctx.player()
	if item == null or node == null or ctx.immediate or not TFieldPose.start_item(node, item.get_icon()):
		return null
	return func() -> bool: return not TFieldPose.is_item_starting(node)


static func player_pose_end(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var node: TesseraPlayer = ctx.player()
	if node != null:
		TFieldPose.end_item(node)
	return null


static func _play(node: TesseraActor, pose: TPose, state: Array[bool]) -> void:
	await TFieldPose.play(node, pose)
	state[0] = true
