extends SceneTree
## In a project made from the Pokémon template: walks into the doors of Oldale's Pokémon Center and
## Littleroot's house and lab, and out again, printing where the player comes in each time (as
## pokeemerald: on the mat facing up inside, one cell under the door facing down outside), and that
## stepping onto the mat does not take the player out.
## godot --path <project> -s res://tools/check_warps.gd

var _player: TesseraPlayer = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	TGameBoot.ensure()
	TSave.new_game()
	TParty.current().clear()
	await _go("res://maps/oldale_town.tscn", Vector2i(6, 17), TDir.UP)
	await _visit("center", TDir.UP)
	await _go("res://maps/littleroot_town.tscn", Vector2i(5, 9), TDir.UP)
	await _visit("house", TDir.UP)
	await _go("res://maps/littleroot_town.tscn", Vector2i(7, 17), TDir.UP)
	await _visit("lab", TDir.UP)
	quit()


func _go(map: String, cell: Vector2i, facing: int) -> void:
	TMapTravel.connection = {"map": map, "cell": cell, "facing": facing}
	change_scene_to_file(map)
	await _wait(40)


func _visit(label: String, into: int) -> void:
	var outside: String = (current_scene as TesseraMap).scene_path().get_file()
	await _hold(into, 12)
	await _wait(90)
	var inside: TesseraMap = current_scene as TesseraMap
	var player: TesseraPlayer = inside.get_players()[0]
	print("WARP %s in: %s %s facing=%d" % [label, inside.scene_path().get_file(), player.actor.cell, player.actor.facing])
	await _hold(TDir.UP, 24)
	await _hold(TDir.DOWN, 22)
	await _wait(10)
	var still: bool = (current_scene as TesseraMap).scene_path().get_file() == inside.scene_path().get_file()
	print("WARP %s stepping back onto the mat keeps you inside: %s %s" % [label, still, (current_scene as TesseraMap).get_players()[0].actor.cell])
	await _hold(TDir.DOWN, 20)
	await _wait(90)
	var back: TesseraMap = current_scene as TesseraMap
	player = back.get_players()[0]
	print("WARP %s out: %s (from %s) %s facing=%d" % [label, back.scene_path().get_file(), outside, player.actor.cell, player.actor.facing])


func _hold(dir: int, frames: int) -> void:
	var action: StringName = TPad.action([0, TPad.DPAD_DOWN, TPad.DPAD_UP, TPad.DPAD_LEFT, TPad.DPAD_RIGHT][dir])
	Input.action_press(action)
	await _wait(frames)
	Input.action_release(action)
	await _wait(2)


func _wait(frames: int) -> void:
	for i: int in frames:
		await process_frame
