extends TTest

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const SCENE_DIR: String = "res://addons/tessera_pokebw2/battle/scene/"


class Rig:
	extends RefCounted
	var viewport: SubViewport
	var scene: TBattleScene
	var client: TSceneScriptClient
	var driver: TSceneDriver
	var finished_winner: String = "-"
	var effects: PackedStringArray = PackedStringArray()

	func on_finished(winner: String) -> void:
		finished_winner = winner

	func on_effect(effect: StringName, _slot: TBattleSlot) -> void:
		effects.append(String(effect))


var packed: PackedScene


func run() -> void:
	packed = load(SCENE_PATH) as PackedScene
	check(packed != null, "battle scene loads")
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	await _test_no_tool_scripts()
	await _test_hides_touch_pad()
	await _test_editor_state()
	await _test_sprite_placement()
	await _test_singles()
	await _test_wild_opening()
	await _test_doubles()
	await _test_mechanics()
	await _test_cancel_reject_run()
	await _test_pointer_and_pad()
	await _test_timed_playback()
	await _test_as_p2()
	await _test_message_wrap()
	for i: int in 4:
		await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check_eq(orphans_after, orphans_before, "no orphan nodes after freeing every scene")


func _rig(fixture: String, seat: String = "p1", speed: float = 0.0) -> Rig:
	var rig: Rig = Rig.new()
	rig.viewport = SubViewport.new()
	rig.viewport.size = Vector2i(640, 360)
	rig.viewport.gui_disable_input = false
	root.add_child(rig.viewport)
	rig.scene = packed.instantiate() as TBattleScene
	rig.viewport.add_child(rig.scene)
	rig.scene.presenter.speed = speed
	rig.scene.finished.connect(rig.on_finished)
	rig.scene.presenter.effects.effect_started.connect(rig.on_effect)
	if not fixture.is_empty():
		rig.client = TSceneScriptClient.from_fixture(FIXTURES + fixture + ".scene.json", seat)
		rig.scene.bind(rig.client)
		rig.client.start()
	rig.driver = TSceneDriver.new(self, rig.scene)
	return rig


## A wild battle's opening (the presenter's `foe_appear_key` set): the wild Pokémon is already there,
## as B2W2's effect 0x231 (`TBattleEffects.wild_appear`), not coming in; the player's comes in.
func _test_wild_opening() -> void:
	var rig: Rig = _rig("")
	rig.scene.presenter.foe_appear_key = &"BW2_BATTLE_WILD_APPEARED"
	rig.client = TSceneScriptClient.from_fixture(FIXTURES + "singles_001.scene.json", "p1")
	rig.scene.bind(rig.client)
	rig.client.start()
	check(await rig.driver.settle(), "wild opening: team preview")
	rig.driver.perform("default")
	check(await rig.driver.settle(), "wild opening: the first turn's menu")
	check_eq(rig.effects.count("wild_appear"), 1, "wild opening: the wild Pokémon appears with effect 0x231")
	check_eq(rig.effects.count("switch_in"), 1, "wild opening: only the player's Pokémon comes in")
	var far: TBattleSlot = rig.scene.slot_for("p2a")
	check(far != null and far.sprite.visible and far.sprite.material == null, "wild opening: the wild Pokémon is shown with its own colours at the end")
	check(_has_containing(rig.scene.presenter.messages, "appeared"), "wild opening: its line is said")
	await _free(rig)


func _free(rig: Rig) -> void:
	rig.viewport.queue_free()
	await process_frame
	await process_frame


func _index_of(messages: PackedStringArray, text: String, from: int = 0) -> int:
	for i: int in range(from, messages.size()):
		if messages[i] == text:
			return i
	return -1


func _has_containing(messages: PackedStringArray, part: String) -> bool:
	for message: String in messages:
		if message.contains(part):
			return true
	return false


func _same_choice(produced: String, expected: String) -> bool:
	var a: PackedStringArray = produced.split(", ")
	var b: PackedStringArray = expected.split(", ")
	if a.size() != b.size():
		return false
	for i: int in a.size():
		var want: PackedStringArray = b[i].split(" ")
		var got: PackedStringArray = a[i].split(" ")
		var want_target: bool = want.size() > 2 and want[2].is_valid_int()
		if want[0] == "move" and not want_target and got.size() > 2 and got[2].is_valid_int():
			got.remove_at(2)
		if " ".join(got) != " ".join(want):
			return false
	return true


func _test_no_tool_scripts() -> void:
	var dir: DirAccess = DirAccess.open(SCENE_DIR)
	var scripts: int = 0
	for file: String in dir.get_files():
		if file.ends_with(".gd"):
			scripts += 1
			var text: String = FileAccess.get_file_as_string(SCENE_DIR + file)
			check(not text.contains("@tool"), file + " has no @tool")
			check(not text.contains(":="), file + " has no inferred declarations")
	check(scripts >= 15, "scene scripts found")


func _test_editor_state() -> void:
	var rig: Rig = _rig("")
	var scene: TBattleScene = rig.scene
	await process_frame
	await process_frame
	var singles: TBattleLayout = scene.layouts[0]
	var doubles: TBattleLayout = scene.layouts[1]
	check(singles.visible and singles.hud.visible, "editor state: singles layout shown")
	check(not doubles.visible and not doubles.hud.visible, "editor state: doubles layout saved hidden")
	check_eq(singles.slots().size(), 2, "singles has two slots")
	check_eq(doubles.slots().size(), 4, "doubles has four slots")
	for layout: TBattleLayout in scene.layouts:
		for slot: TBattleSlot in layout.slots():
			check(slot.sprite != null and slot.sprite.texture != null, "slot %s has a sample sprite" % slot.get_path())
			check(slot.hp_box != null, "slot %s has its HP box" % slot.name)
	var near_box: TBattleHpBox = singles.slots()[1].hp_box
	check(near_box.hp_text != null and near_box.hp_text.text == "108/150", "player HP box shows sample numbers (B2W2's figures)")
	check(singles.slots()[0].hp_box.hp_text == null and singles.slots()[0].hp_box.hp_digits == null, "foe HP box has no numbers")
	check(scene.command_menu.visible and scene.message_box.visible, "command menu and message box shown")
	check(not scene.move_menu.visible and not scene.party_menu.visible, "submenus saved hidden")
	check_eq(scene.move_menu.move_buttons.size(), 4, "four move buttons")
	check_eq(scene.party_menu.buttons.size(), 6, "six party buttons")
	check_eq(scene.target_menu.far_buttons.size() + scene.target_menu.near_buttons.size(), 4, "four target buttons")
	for layout: TBattleLayout in scene.layouts:
		for other: TBattleLayout in scene.layouts:
			other.set_shown(other == layout)
		await create_timer(0.6).timeout
		_check_no_overlap(scene, layout)
	scene.layouts[0].set_shown(true)
	scene.layouts[1].set_shown(false)
	for button: Button in [scene.command_menu.fight_button, scene.command_menu.run_button]:
		check(button.size.y >= 26.0 and button.size.x >= 64.0, "command buttons keep the PBS pill size (%s)" % str(button.size))
	await _free(rig)


func _plate_rect(box: TBattleHpBox) -> Rect2:
	var plate: Control = box.get_node_or_null(^"Frame/Plate") as Control
	return plate.get_global_rect() if plate != null else box.get_global_rect()


## The HP boxes stay on screen and their plates apart (B2W2 stacks a double battle's boxes so that a
## name stands beside the plate above it). They may sit under the menus. In a single battle the
## player's box stays clear of the foe; in a double one B2W2 puts the player's boxes over the foes'
## feet, so that is not checked there.
func _check_no_overlap(_scene: TBattleScene, layout: TBattleLayout) -> void:
	for slot: TBattleSlot in layout.slots():
		var box: Rect2 = slot.hp_box.get_global_rect()
		check(Rect2(0, 0, 640, 360).grow(1.0).encloses(box), "%s/%s HP box inside the screen (%s)" % [layout.name, slot.name, str(box)])
		for other: TBattleSlot in layout.slots():
			if other != slot:
				check(not _plate_rect(slot.hp_box).intersects(_plate_rect(other.hp_box)), "%s: HP boxes of %s and %s apart" % [layout.name, slot.name, other.name])
			if other.near or layout.per_side > 1:
				continue
			var sprite: Rect2 = other.sprite.get_global_transform() * other.sprite.get_rect()
			check(not box.intersects(sprite), "%s/%s HP box clear of the foe sprite %s (%s, %s)" % [layout.name, slot.name, other.name, str(box), str(sprite)])


func _overlap(a: Rect2, b: Rect2) -> float:
	var inside: Rect2 = a.intersection(b)
	return inside.get_area() if inside.has_area() else 0.0


func _test_sprite_placement() -> void:
	var rig: Rig = _rig("")
	var scene: TBattleScene = rig.scene
	await process_frame
	var species: PackedStringArray = PackedStringArray(["Pikachu", "Charizard", "Charizard-Mega-X", "Charizard-Gmax",
		"Lucario", "Lucario-Mega", "Eevee", "Eevee-Gmax", "Pikachu-Gmax", "Gengar-Gmax", "Lapras-Gmax", "Snorlax-Gmax", "Blissey"])
	for layout: TBattleLayout in scene.layouts:
		for other: TBattleLayout in scene.layouts:
			other.set_shown(other == layout)
		await process_frame
		var rects: Dictionary[TBattleSlot, Array] = {}
		for slot: TBattleSlot in layout.slots():
			var list: Array[Rect2] = []
			for name: String in species:
				slot.set_sheet(scene.sprite_provider.sheet(name, slot.near), Color.WHITE)
				slot.reset_sprite()
				var rect: Rect2 = slot.visible_rect()
				list.append(rect)
				if not name.ends_with("-Gmax"):
					check(rect.end.x > 0.0 and rect.position.x < 640.0 and rect.end.y > 0.0 and rect.position.y < 360.0, "%s/%s: %s on screen (%s)" % [layout.name, slot.name, name, str(rect)])
			rects[slot] = list
		for slot: TBattleSlot in layout.slots():
			for i: int in species.size():
				var rect: Rect2 = rects[slot][i]
				if species[i].ends_with("-Gmax"):
					continue
				for other: TBattleSlot in layout.slots():
					var box: Rect2 = other.hp_box.get_global_rect()
					if not slot.near and not other.near:
						var share: float = _overlap(rect, box) / box.get_area()
						check(share <= 0.05, "%s/%s: %s clear of %s's HP box (%.0f %%)" % [layout.name, slot.name, species[i], other.name, share * 100.0])
		for slot: TBattleSlot in layout.slots():
			var layout_scale: Vector2 = slot.rest_scale * TSpeciesSheet.ANIMATED_SCALE * slot.sprite_scale
			check(is_equal_approx(fmod(layout_scale.x, 1.0), 0.0), "%s/%s: shown at a whole-number scale (%s)" % [layout.name, slot.name, str(layout_scale)])
			for name: String in ["Pikachu", "Charizard", "Lucario", "Eevee"]:
				slot.set_sheet(scene.sprite_provider.sheet(name, slot.near), Color.WHITE)
				check(slot.full_scale().is_equal_approx(layout_scale), "%s/%s: %s at the layout scale, not fitted" % [layout.name, slot.name, name])
			for name: String in ["Charizard-Mega-X", "Charizard-Gmax", "Lucario-Mega"]:
				slot.set_sheet(scene.sprite_provider.sheet(name, slot.near), Color.WHITE)
				check(slot.full_scale().is_equal_approx(layout_scale), "%s/%s: %s at the same pixel size as every sheet, never resized" % [layout.name, slot.name, name])
			var charizard: float = rects[slot][species.find("Charizard")].size.y
			var pikachu: float = rects[slot][species.find("Pikachu")].size.y
			check(charizard > pikachu, "%s/%s: Charizard taller than Pikachu (%.0f, %.0f)" % [layout.name, slot.name, charizard, pikachu])
			slot.clear()
	scene.layouts[0].set_shown(true)
	scene.layouts[1].set_shown(false)
	await _free(rig)


func _test_singles() -> void:
	var rig: Rig = _rig("singles_001")
	var scene: TBattleScene = rig.scene
	check(await rig.driver.settle(), "singles: team preview opens")
	check(scene.party_menu.visible and scene.party_menu.mode == TBattlePartyMenu.Mode.PREVIEW, "singles: lead picker")
	rig.driver.perform("default")
	check_eq(rig.client.choices[0], "team 123456", "singles: team choice")
	check(await rig.driver.settle(), "singles: first turn menu")
	var messages: PackedStringArray = scene.presenter.messages
	var go: int = _index_of(messages, "Go! Skeledirge!")
	var sent: int = _index_of(messages, "Bot 2 sent out Cetitan!")
	check(go >= 0 and sent > go, "singles: switch-in messages in order (%s)" % str(messages))
	check(scene.command_menu.visible, "singles: command menu")
	check_eq(scene.message_box.text(), "What will Skeledirge do?", "singles: prompt")
	var near: TBattleSlot = scene.slot_for("p1a")
	var far: TBattleSlot = scene.slot_for("p2a")
	check(near != null and near.near and far != null and not far.near, "singles: own side is near")
	check_eq(near.hp_box.hp_text.text, "294/294", "singles: exact own HP")
	check_eq(far.hp_box.hp_bar.value, 413.0, "singles: foe HP bar")
	check_eq(near.hp_box.name_label.text, "Skeledirge", "singles: name")
	check_eq(near.hp_box.level_label.text, "79", "singles: level (the plate draws Lv)")
	scene.command_menu.fight_button.pressed.emit()
	check(scene.move_menu.visible and not scene.command_menu.visible, "singles: move menu")
	check(scene.move_menu.tera_toggle.visible, "singles: tera toggle offered")
	check(not scene.move_menu.mega_toggle.visible and not scene.move_menu.z_toggle.visible and not scene.move_menu.dynamax_toggle.visible, "singles: other mechanics hidden")
	check_eq(scene.move_menu.tera_toggle.text, "Tera Fairy", "singles: tera type shown")
	check_eq(scene.move_menu.move_buttons[0].name_label.text, "Torch Song", "singles: move name")
	var move_button: TBattleMoveButton = scene.move_menu.move_buttons[0]
	check(move_button.type_name.to_lower() == "fire" and move_button.type_label != null and move_button.type_label.visible and not move_button.type_label.text.is_empty(), "singles: move type (its name, in the type's colour)")
	check(scene.move_menu.move_buttons[0].get_theme_stylebox(&"normal") is StyleBoxTexture and (scene.move_menu.move_buttons[0].get_theme_stylebox(&"normal") as StyleBoxTexture).texture.resource_path.ends_with("move_fire_normal.png"), "singles: the plate in the move type's colour")
	check_eq(scene.move_menu.move_buttons[0].pp_label.text, "16/16", "singles: move PP (the numbers alone)")
	scene.move_menu.back_button.pressed.emit()
	check(scene.command_menu.visible, "singles: back to commands")
	rig.driver.perform("move 2 terastallize")
	check_eq(rig.client.choices[1], "move 2 terastallize", "singles: move with tera")
	check(scene.wait_panel.visible, "singles: waiting with cancel")
	check(await rig.driver.settle(), "singles: second turn menu")
	messages = scene.presenter.messages
	var liquidation: int = _index_of(messages, "The opposing Cetitan used\nLiquidation!")
	var slack: int = _index_of(messages, "Skeledirge used\nSlack Off!")
	check(liquidation >= 0 and slack > liquidation, "singles: move messages in order")
	check(_index_of(messages, "Skeledirge has Terastallized into the Fairy type!") >= 0, "singles: tera message")
	check_eq(near.hp_box.hp_text.text, "289/294", "singles: HP after heal")
	check_eq(near.hp_box.hp, 289.0, "singles: HP value after heal")
	check(near.hp_box.tera_badge.visible and far.hp_box.tera_badge.visible, "singles: tera badges")
	check(not near.hp_box.mega_badge.visible and not near.hp_box.status_badge.visible, "singles: no stray badges")
	await _check_replay_from(rig, 2, "singles_001")
	messages = scene.presenter.messages
	check(_has_containing(messages, "fainted!"), "singles: faint messages")
	check(_has_containing(messages, "Bot 1 won the battle!"), "singles: win message")
	check(rig.effects.has("faint") and rig.effects.has("switch_in") and rig.effects.has("hit"), "singles: effect hooks ran")
	var forced: int = 0
	for choice: String in rig.client.choices:
		if choice.begins_with("switch"):
			forced += 1
	check(forced > 0, "singles: switch choices produced")
	await _free(rig)


func _check_replay_from(rig: Rig, start: int, label: String) -> void:
	var expected: PackedStringArray = rig.client.expected_choices
	var index: int = start
	while await rig.driver.settle() and not rig.scene.ended:
		rig.driver.perform(expected[index] if index < expected.size() else "default")
		index += 1
	check_eq(rig.client.choices.size(), rig.client.request_count(), label + ": one choice per request")
	var exact: int = 0
	var compared: int = 0
	for i: int in range(start, mini(expected.size(), rig.client.choices.size())):
		if expected[i] == "default":
			continue
		compared += 1
		if _same_choice(rig.client.choices[i], expected[i]):
			exact += 1
		else:
			check(false, "%s: choice %d is %s, log has %s" % [label, i, rig.client.choices[i], expected[i]])
	print("%s: %d/%d logged choices reproduced through the menus" % [label, exact, compared])
	check(rig.scene.ended, label + ": scene ended")
	check_eq(rig.finished_winner, rig.client.winner_name, label + ": finished with the winner")
	check(not rig.scene.is_choosing(), label + ": no menu left open")


func _test_doubles() -> void:
	var rig: Rig = _rig("doubles_001")
	var scene: TBattleScene = rig.scene
	check(await rig.driver.settle(), "doubles: team preview")
	rig.driver.perform("default")
	check_eq(rig.client.choices[0], "team 123456", "doubles: two leads then the rest")
	check(await rig.driver.settle(), "doubles: first turn")
	check(scene.layouts[1].visible and not scene.layouts[0].visible, "doubles: doubles layout shown")
	check(scene.slot_for("p1b") != null and scene.slot_for("p2b") != null, "doubles: b slots mapped")
	check_eq(scene.slot_for("p1b").hp_box.name_label.text, "Quaquaval", "doubles: second own Pokémon")
	scene.command_menu.fight_button.pressed.emit()
	scene.move_menu.move_buttons[3].pressed.emit()
	check(scene.target_menu.visible, "doubles: Population Bomb asks for a target")
	check(scene.target_menu.near_buttons[0].disabled, "doubles: cannot target itself")
	check(not scene.target_menu.far_buttons[0].disabled and not scene.target_menu.near_buttons[1].disabled, "doubles: foes and ally targetable")
	check_eq((scene.target_menu.near_buttons[1].find_child("Name", true, false) as Label).text, "Quaquaval", "doubles: target names")
	scene.target_menu.back_button.pressed.emit()
	check(scene.move_menu.visible, "doubles: target back returns to moves")
	scene.move_menu.move_buttons[3].pressed.emit()
	scene.target_menu.far_buttons[1].pressed.emit()
	check(scene.command_menu.visible and scene.command_menu.back_button.visible, "doubles: second slot can go back")
	check_eq(scene.message_box.text(), "What will Quaquaval do?", "doubles: second prompt")
	scene.command_menu.back_button.pressed.emit()
	check_eq(scene.message_box.text(), "What will Ditto do?", "doubles: back to the first slot")
	check(not scene.command_menu.back_button.visible, "doubles: first slot has no back")
	scene.command_menu.fight_button.pressed.emit()
	scene.move_menu.move_buttons[0].pressed.emit()
	check(scene.command_menu.visible, "doubles: a self move needs no target")
	scene.command_menu.fight_button.pressed.emit()
	scene.move_menu.move_buttons[1].pressed.emit()
	scene.target_menu.far_buttons[1].pressed.emit()
	check_eq(rig.client.choices[1], "move 1, move 2 2", "doubles: two moves, target only where needed")
	await _check_replay_from(rig, 2, "doubles_001")
	var found_switch_pass: bool = false
	var found_tera_target: bool = false
	for choice: String in rig.client.choices:
		found_switch_pass = found_switch_pass or choice == "switch 4, pass"
		found_tera_target = found_tera_target or choice == "move 4 1 terastallize, move 2 2"
	check(found_switch_pass, "doubles: forced switch with pass")
	check(found_tera_target, "doubles: target and tera flag in one slot")
	await _free(rig)


func _test_mechanics() -> void:
	var cases: Array[Array] = [
		["mech_mega_abomasite", "move 1 mega", "has Mega Evolved!", "mega"],
		["mech_z_aloraichiumz", "move 1 zmove", "Z-Power", "z_power"],
		["mech_dynamax_gen8", "move 1 dynamax", "Dynamaxed!", "dynamax"],
		["mech_tera_bug", "move 2 terastallize", "Terastallized into the Bug type!", "terastallize"],
		["mech_doubles_tera_bug", "move 2 1 terastallize, move 1", "Terastallized into the Bug type!", "terastallize"],
	]
	for entry: Array in cases:
		var name: String = entry[0]
		var rig: Rig = _rig(name)
		var scene: TBattleScene = rig.scene
		await rig.driver.settle()
		rig.driver.perform("default")
		await rig.driver.settle()
		scene.command_menu.fight_button.pressed.emit()
		var menu: TBattleMoveMenu = scene.move_menu
		match String(entry[3]):
			"mega":
				check(menu.mega_toggle.visible and not menu.tera_toggle.visible, name + ": mega toggle only")
			"z_power":
				check(menu.z_toggle.visible, name + ": Z toggle")
				menu.z_toggle.button_pressed = true
				check_eq(menu.move_buttons[0].name_label.text, "Stoked Sparksurfer", name + ": Z-Move name shown")
				check(menu.move_buttons[1].disabled, name + ": move without Z-Move disabled")
				menu.z_toggle.button_pressed = false
				check_eq(menu.move_buttons[0].name_label.text, "Thunderbolt", name + ": back to regular moves")
			"dynamax":
				check(menu.dynamax_toggle.visible, name + ": dynamax toggle")
				menu.dynamax_toggle.button_pressed = true
				check_eq(menu.move_buttons[0].name_label.text, "G-Max Finale", name + ": G-Max Move shown")
				check_eq(menu.move_buttons[1].name_label.text, "Max Guard", name + ": Max Move shown")
				menu.dynamax_toggle.button_pressed = false
				check_eq(menu.move_buttons[0].name_label.text, "Dazzling Gleam", name + ": back to regular moves")
			"terastallize":
				check(menu.tera_toggle.visible, name + ": tera toggle")
		menu.back_button.pressed.emit()
		rig.driver.perform(String(entry[1]))
		check_eq(rig.client.choices[1], String(entry[1]), name + ": choice string")
		await _check_replay_from(rig, 2, name)
		check(_has_containing(scene.presenter.messages, String(entry[2])), name + ": mechanic message")
		check(rig.effects.has(String(entry[3])), name + ": mechanic effect hook")
		if String(entry[3]) == "mega":
			check(_has_mega_badge_seen(scene), name + ": mega state recorded")
		await _free(rig)


func _has_mega_badge_seen(scene: TBattleScene) -> bool:
	for mon: TBattleState.Mon in scene.presenter.state.mons.values():
		if mon.mega and mon.species.ends_with("-Mega"):
			return true
	return false


func _test_cancel_reject_run() -> void:
	var rig: Rig = _rig("mech_tera_bug")
	var scene: TBattleScene = rig.scene
	rig.client.hold = true
	await rig.driver.settle()
	rig.driver.perform("default")
	rig.client.release()
	await rig.driver.settle()
	rig.driver.perform("move 1")
	check(scene.wait_panel.visible and not scene.is_choosing(), "cancel: waiting panel shown")
	scene.wait_cancel_button.pressed.emit()
	check_eq(rig.client.undo_count, 1, "cancel: client.undo called")
	check(scene.command_menu.visible and not scene.wait_panel.visible, "cancel: menu reopened")
	rig.driver.perform("move 2")
	rig.client.choice_rejected.emit("[Invalid choice] test reason")
	await process_frame
	await process_frame
	check(scene.command_menu.visible, "reject: menu reopened")
	check(scene.message_box.text().contains("test reason"), "reject: reason shown")
	scene.command_menu.run_button.pressed.emit()
	check(scene.command_menu.is_run_armed() and not rig.client.forfeited, "run: first press asks")
	var run_caption: Label = TBattleCommandMenu.caption(scene.command_menu.run_button)
	check_eq(run_caption.text if run_caption != null else scene.command_menu.run_button.text, "BATTLE_COMMAND_RUN_CONFIRM", "run: confirm text")
	scene.command_menu.run_button.pressed.emit()
	check(rig.client.forfeited, "run: forfeit sent")
	await _free(rig)


func _test_pointer_and_pad() -> void:
	for action: StringName in [&"pad_a", &"pad_b", &"pad_dpad_right"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var rig: Rig = _rig("singles_001")
	var scene: TBattleScene = rig.scene
	await rig.driver.settle()
	rig.driver.perform("default")
	await rig.driver.settle()
	var fight: Button = scene.command_menu.fight_button
	var center: Vector2 = fight.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = center
		click.global_position = center
		rig.viewport.push_input(click)
	await process_frame
	check(scene.move_menu.visible, "pointer: click on Fight opens the moves")
	rig.viewport.push_input(_action(&"pad_b"))
	await process_frame
	check(scene.command_menu.visible, "pad: B goes back")
	check(rig.viewport.gui_get_focus_owner() == fight, "pad: Fight focused")
	rig.viewport.push_input(_action(&"pad_dpad_right"))
	await process_frame
	await process_frame
	check(rig.viewport.gui_get_focus_owner() == scene.command_menu.party_button, "pad: right moves along the row to Pokémon")
	rig.viewport.push_input(_action(&"pad_a"))
	await process_frame
	check(scene.party_menu.visible, "pad: A presses the focused button")
	rig.viewport.push_input(_action(&"pad_b"))
	await process_frame
	check(scene.command_menu.visible, "pad: B closes the party menu")
	await _free(rig)


func _action(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _test_timed_playback() -> void:
	var rig: Rig = _rig("singles_001", "p1", 20.0)
	var scene: TBattleScene = rig.scene
	await rig.driver.settle()
	rig.driver.perform("default")
	await rig.driver.settle()
	rig.driver.perform("move 2 terastallize")
	var saw_busy: bool = false
	for i: int in 3:
		await process_frame
		saw_busy = saw_busy or scene.presenter.is_busy()
	check(saw_busy, "timed: the presenter plays over several frames")
	check(not scene.is_choosing(), "timed: no menu while the turn plays")
	check(await rig.driver.settle(), "timed: menu returns after the turn")
	check_eq(scene.slot_for("p1a").hp_box.hp_text.text, "289/294", "timed: HP tween reaches the exact value")
	await _free(rig)


func _test_as_p2() -> void:
	var rig: Rig = _rig("mech_tera_bug", "p2")
	var scene: TBattleScene = rig.scene
	await _check_replay_from(rig, 0, "mech_tera_bug as p2")
	check(_index_of(scene.presenter.messages, "Go! Blissey!") >= 0, "p2: own switch message")
	check(_index_of(scene.presenter.messages, "The opposing Garchomp used\nTera Blast!") >= 0, "p2: foe named as opposing")
	await _free(rig)


func _test_hides_touch_pad() -> void:
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	root.add_child(scene)
	check(TTouchControls.hidden_by.has(TBattleScene.HIDES_PAD), "the on-screen pad hides while a battle shows")
	scene.queue_free()
	await process_frame
	check(not TTouchControls.hidden_by.has(TBattleScene.HIDES_PAD), "and comes back when it closes")


## A message is laid out whole before it is typed: every letter shows, while typing, where it is
## once the whole message is shown (no word jumps to the next line half typed).
func _test_message_wrap() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var box: TBattleMessageBox = (load(SCENE_DIR + "message_box.tscn") as PackedScene).instantiate() as TBattleMessageBox
	viewport.add_child(box)
	await process_frame
	var text: String = "The opposing Kyurem's Dragon Dance sharply raised its Attack and its Speed, and Charizard is getting pumped up for the next turn!"
	box.show_text(text, true)
	await process_frame
	var lines: int = box.label.get_line_count()
	check(lines >= 2, "message wrap: the sample message takes two lines or more")
	var places: Array[Rect2] = []
	for i: int in text.length():
		places.append(box.label.get_character_bounds(i))
	var moved: int = 0
	for shown: int in range(1, text.length() + 1):
		box.label.visible_characters = shown
		var place: Rect2 = box.label.get_character_bounds(shown - 1)
		if text[shown - 1] != " " and not place.position.is_equal_approx(places[shown - 1].position):
			moved += 1
	check_eq(moved, 0, "message wrap: no letter moves while the message is typed")
	viewport.queue_free()
	await process_frame
