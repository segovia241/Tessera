class_name TSceneDriver
extends RefCounted
## Drives a TBattleScene through its buttons the way a player would, to produce a given Showdown
## choice. Buttons are pressed by emitting their `pressed` signal, toggles by setting
## `button_pressed`, exactly what a tap, a click or the pad's A does.

var tree: SceneTree
var scene: TBattleScene


func _init(scene_tree: SceneTree, battle_scene: TBattleScene) -> void:
	tree = scene_tree
	scene = battle_scene


func settle(limit: int = 600) -> bool:
	for i: int in limit:
		await tree.process_frame
		if scene.ended or (scene.is_choosing() and not scene.presenter.is_busy()):
			return true
	return false


## Performs `expected` (one request's choice, as in a Showdown input log) through the menus.
func perform(expected: String) -> void:
	var request: TBattleRequest = scene.request
	if request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
		var order: String = expected.substr(5) if expected.begins_with("team ") else ""
		var leads: int = mini(scene.per_side(), request.team.size())
		for i: int in leads:
			var position: int = int(order[i]) if i < order.length() else _first_free_preview()
			scene.party_menu.buttons[position - 1].pressed.emit()
		return
	var parts: PackedStringArray = expected.split(", ")
	for part: String in parts:
		if part == "pass":
			continue
		if not scene.is_choosing():
			return
		var tokens: PackedStringArray = part.split(" ")
		match tokens[0]:
			"switch":
				if scene.command_menu.visible:
					scene.command_menu.party_button.pressed.emit()
				scene.party_menu.buttons[int(tokens[1]) - 1].pressed.emit()
			"move":
				_move(int(tokens[1]), tokens.slice(2))
			_:
				if scene.party_menu.visible:
					_press_first(scene.party_menu.buttons)
				else:
					_move(0, PackedStringArray())


func _move(number: int, rest: PackedStringArray) -> void:
	scene.command_menu.fight_button.pressed.emit()
	var target: int = 0
	var mechanic: String = ""
	for token: String in rest:
		if token.is_valid_int():
			target = int(token)
		else:
			mechanic = token
	if not mechanic.is_empty():
		var toggle: Button = scene.move_menu._toggle_for(mechanic)
		toggle.button_pressed = true
	if number <= 0:
		for button: TBattleMoveButton in scene.move_menu.move_buttons:
			if button.visible and not button.disabled:
				button.pressed.emit()
				break
	else:
		scene.move_menu.move_buttons[number - 1].pressed.emit()
	if scene.target_menu.visible:
		if target > 0:
			scene.target_menu.far_buttons[target - 1].pressed.emit()
		elif target < 0:
			scene.target_menu.near_buttons[-target - 1].pressed.emit()
		else:
			var buttons: Array[Button] = []
			buttons.append_array(scene.target_menu.far_buttons)
			buttons.append_array(scene.target_menu.near_buttons)
			_press_first(buttons)


func _press_first(buttons: Array) -> void:
	for button: Variant in buttons:
		var base: BaseButton = button as BaseButton
		if base.visible and not base.disabled:
			base.pressed.emit()
			return


func _first_free_preview() -> int:
	for i: int in scene.party_menu.buttons.size():
		var button: TBattlePartyButton = scene.party_menu.buttons[i]
		if button.visible and not button.disabled:
			return i + 1
	return 1


## Plays a whole recorded battle through the menus. Returns how many choices matched the log.
func play_all(client: TSceneScriptClient) -> int:
	var matched: int = 0
	var index: int = 0
	while await settle() and not scene.ended:
		var expected: String = client.expected_choices[index] if index < client.expected_choices.size() else "default"
		var before: int = client.choices.size()
		perform(expected)
		if client.choices.size() > before and client.choices[before] == expected:
			matched += 1
		index += 1
	return matched
