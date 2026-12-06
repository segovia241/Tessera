extends TTest

const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const CAMERA_DIR: String = "res://addons/tessera_pokebw2/battle/camera/"
const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"
const P: Script = preload("res://addons/tessera_pokebw2/battle/camera/t_battle_camera_presets.gd")

## Showdown's protocol for p1 (pokemon-showdown, gen9customgame, seed 1,2,3,4): turn 1 Pikachu's
## Growl then Lucario's Work Up, turn 2 Lucario's Shell Smash then Pikachu's Tackle.
const SINGLES_LINES: PackedStringArray = [
	"|gametype|singles", "|player|p1|A||", "|player|p2|B||", "|gen|9", "|teamsize|p1|1", "|teamsize|p2|1", "|start",
	"|switch|p1a: Lucario|Lucario, L50, M|145/145", "|switch|p2a: Pikachu|Pikachu, L50, M|110/110", "|turn|1",
	"|move|p2a: Pikachu|Growl|p1a: Lucario", "|-unboost|p1a: Lucario|atk|1",
	"|move|p1a: Lucario|Work Up|p1a: Lucario", "|-boost|p1a: Lucario|atk|1", "|-boost|p1a: Lucario|spa|1",
	"|", "|upkeep", "|turn|2",
	"|move|p1a: Lucario|Shell Smash|p1a: Lucario", "|-unboost|p1a: Lucario|def|1", "|-unboost|p1a: Lucario|spd|1",
	"|-boost|p1a: Lucario|atk|2", "|-boost|p1a: Lucario|spa|2", "|-boost|p1a: Lucario|spe|2",
	"|move|p2a: Pikachu|Tackle|p1a: Lucario", "|-resisted|p1a: Lucario", "|-damage|p1a: Lucario|135/145",
	"|", "|upkeep", "|turn|3",
]
## Showdown's protocol for p1 (gen9doublescustomgame): all four use Growl.
const DOUBLES_LINES: PackedStringArray = [
	"|gametype|doubles", "|player|p1|A||", "|player|p2|B||", "|gen|9", "|teamsize|p1|2", "|teamsize|p2|2", "|start",
	"|switch|p1a: Lucario|Lucario, L50, M|145/145", "|switch|p1b: Eevee|Eevee, L50, M|130/130",
	"|switch|p2a: Pikachu|Pikachu, L50, M|110/110", "|switch|p2b: Charizard|Charizard, L50, M|153/153", "|turn|1",
	"|move|p2b: Charizard|Growl|p1a: Lucario|[spread] p1a,p1b", "|-unboost|p1a: Lucario|atk|1", "|-unboost|p1b: Eevee|atk|1",
	"|move|p2a: Pikachu|Growl|p1b: Eevee|[spread] p1a,p1b", "|-unboost|p1a: Lucario|atk|1", "|-unboost|p1b: Eevee|atk|1",
	"|move|p1a: Lucario|Growl|p2a: Pikachu|[spread] p2a,p2b", "|-unboost|p2a: Pikachu|atk|1", "|-unboost|p2b: Charizard|atk|1",
	"|move|p1b: Eevee|Growl|p2b: Charizard|[spread] p2a,p2b", "|-unboost|p2a: Pikachu|atk|1", "|-unboost|p2b: Charizard|atk|1",
	"|", "|upkeep", "|turn|2",
]


class Rig:
	extends RefCounted
	var viewport: SubViewport
	var scene: TBattleScene
	var client: TSceneScriptClient
	var log: PackedStringArray = PackedStringArray()
	var ui_hidden_on_shot: Array[bool] = []
	var ui_shown_on_stat: Array[bool] = []
	var in_move: bool = false
	var moves_seen: int = 0

	func on_shot(shot: StringName) -> void:
		log.append("shot:" + String(shot))
		if in_move:
			ui_hidden_on_shot.append(_all_hidden())

	func on_animation(_move_id: String) -> void:
		in_move = true
		moves_seen += 1
		ui_hidden_on_shot.append(_all_hidden())

	func on_animation_end(_move_id: String) -> void:
		in_move = false

	func on_effect(effect: StringName, _slot: TBattleSlot) -> void:
		log.append("fx:" + String(effect))
		if effect == &"stat_up" or effect == &"stat_down":
			ui_shown_on_stat.append(_all_shown())

	func on_message(text: String) -> void:
		log.append("msg:" + text)

	func _all_hidden() -> bool:
		if scene.message_box.is_visible_in_tree():
			return false
		for slot: TBattleSlot in scene.active_slots():
			if slot.hp_box != null and slot.hp_box.is_visible_in_tree():
				return false
		return true

	func _all_shown() -> bool:
		if not scene.message_box.is_visible_in_tree():
			return false
		for slot: TBattleSlot in scene.active_slots():
			if slot.mon != null and slot.hp_box != null and not slot.hp_box.is_visible_in_tree():
				return false
		return true

	## The log from the message containing `start` to the next "used" message.
	func slice(start: String) -> PackedStringArray:
		var out: PackedStringArray = PackedStringArray()
		var inside: bool = false
		for entry: String in log:
			if entry.begins_with("msg:") and entry.contains(" used\n"):
				if inside:
					break
				inside = entry.contains(start)
			if inside:
				out.append(entry)
		return out


var packed: PackedScene


func run() -> void:
	packed = load(SCENE_PATH) as PackedScene
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_test_sources()
	_test_mover()
	_test_resolver()
	_test_data()
	await _test_pixel_perfect()
	await _test_editor_framing()
	await _test_backdrop_coverage()
	await _test_out_of_view()
	await _test_work_up_singles()
	await _test_doubles_growl()
	await _test_fallback_and_faint_rules()
	await _test_command_menu_doubles()
	await _test_idle_wander()
	await _test_idle_wander_smooth()
	await _test_timed_rest()
	for i: int in 4:
		await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check_eq(orphans_after, orphans_before, "no orphan nodes after freeing every scene")


func _test_sources() -> void:
	var count: int = 0
	for file: String in DirAccess.get_files_at(CAMERA_DIR):
		if file.ends_with(".gd"):
			count += 1
			var text: String = FileAccess.get_file_as_string(CAMERA_DIR + file)
			check(not text.contains("@tool"), file + " has no @tool")
			check(not text.contains(":="), file + " has no inferred declarations")
	check(count >= 6, "camera scripts found")


func _run_mover(frames: int, wait: int, brake: int, goal: Vector3) -> Vector2i:
	var mover: TBattleCameraMover = TBattleCameraMover.new()
	mover.cut(Vector3(0.0, 0.0, 1.0))
	mover.move_to(goal, frames, wait, brake)
	var ticks: int = 0
	var overshoot: bool = false
	while mover.is_moving() and ticks < 10000:
		mover.tick()
		ticks += 1
		var value: Vector3 = mover.state()
		if value.x > goal.x + 0.0001 or value.y < goal.y - 0.0001 or value.z > goal.z + 0.0001:
			overshoot = true
	check(not overshoot, "mover never passes its goal (%d/%d/%d)" % [frames, wait, brake])
	check(mover.state().is_equal_approx(goal), "mover ends on its goal (%d/%d/%d)" % [frames, wait, brake])
	return Vector2i(mover.steps_taken, ticks)


func _test_mover() -> void:
	var goal: Vector3 = Vector3(160.0, -48.0, 1.5)
	check_eq(_run_mover(16, 0, 8, goal), Vector2i(25, 25), "16 frames brake 8: 25 steps (2f - b + 1)")
	check_eq(_run_mover(16, 0, 16, goal), Vector2i(17, 17), "brake == frames brakes on the last step: 17 steps")
	check_eq(_run_mover(16, 0, 0, goal), Vector2i(16, 16), "brake 0: no brake")
	check_eq(_run_mover(16, 0, 20, goal), Vector2i(16, 16), "brake > frames: no brake")
	check_eq(_run_mover(24, 0, 0, goal), Vector2i(24, 24), "24 frames: 24 steps")
	check_eq(_run_mover(4, 2, 0, goal), Vector2i(4, 12), "wait 2: one step every 3 ticks")
	var spaced: TBattleCameraMover = TBattleCameraMover.new()
	spaced.cut(Vector3.ZERO)
	spaced.move_to(Vector3(30.0, 0.0, 0.0), 3, 1, 0)
	var seen: PackedFloat64Array = PackedFloat64Array()
	for i: int in 6:
		spaced.tick()
		seen.append(spaced.state().x)
	check_eq(seen, PackedFloat64Array([0.0, 10.0, 10.0, 20.0, 20.0, 30.0]), "wait 1 spaces the steps")
	var braked: TBattleCameraMover = TBattleCameraMover.new()
	braked.cut(Vector3.ZERO)
	braked.move_to(Vector3(16.0, 0.0, 0.0), 4, 0, 2)
	var steps: PackedFloat64Array = PackedFloat64Array()
	for i: int in 7:
		braked.tick()
		steps.append(braked.state().x)
	check_eq(steps, PackedFloat64Array([4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0]), "the steps are halved once at the brake")
	var shaker: TBattleCameraMover = TBattleCameraMover.new()
	shaker.shake(1, 0.4, 2, 0, 1)
	var xs: PackedFloat64Array = PackedFloat64Array()
	while shaker.is_moving() and xs.size() < 100:
		shaker.tick()
		xs.append(snappedf(shaker.shake_offset.x, 0.0001))
	check_eq(xs, PackedFloat64Array([0.2, 0.4, 0.2, 0.0, -0.2, -0.4, -0.2, 0.0]), "shake: a triangle wave of 4 * frames steps")
	check(shaker.shake_offset == Vector2.ZERO and shaker.state() == Vector3(320.0, 180.0, 1.0), "shake returns to rest and moves nothing else")


func _test_resolver() -> void:
	var none: int = TBattleCameraRig.POS_NONE
	var sp: int = TBattleCameraRig.POS_SINGLE_PLAYER
	var se: int = TBattleCameraRig.POS_SINGLE_ENEMY
	var p1: int = TBattleCameraRig.POS_PLAYER_1
	var e1: int = TBattleCameraRig.POS_ENEMY_1
	var p2: int = TBattleCameraRig.POS_PLAYER_2
	var e2: int = TBattleCameraRig.POS_ENEMY_2
	var sel: int = P.TARGET_SELECTED
	var cases: Array[Array] = [
		[P.DEFAULT, sp, se, sel, false, &"default"],
		[P.ATTACKER, sp, se, sel, false, &"single_player"],
		[P.ATTACKER, se, sp, sel, false, &"single_enemy"],
		[P.DEFENDER, sp, se, sel, false, &"single_enemy"],
		[P.DEFENDER, se, sp, sel, false, &"single_player"],
		[P.DEFENDER, sp, none, sel, false, &"single_enemy"],
		[P.ATTACKER_SLOT, sp, se, sel, false, &""],
		[P.DEFENDER_SLOT, sp, se, sel, false, &""],
		[P.WIDE, sp, se, sel, false, &""],
		[P.DEFAULT_ALT, sp, se, sel, false, &"default"],
		[P.DEFENDER, sp, se, P.TARGET_ALL_ADJACENT, false, &"single_enemy"],
		[P.DEFENDER, sp, none, P.TARGET_FIELD, false, &"single_enemy"],
		[P.DEFENDER, sp, sp, P.TARGET_USER_SIDE, false, &"single_player"],
		[P.DEFENDER, se, se, P.TARGET_USER_SIDE, false, &"single_enemy"],
		[P.DEFENDER, sp, none, P.TARGET_FOE_SIDE, false, &"single_enemy"],
		[P.ATTACKER_SIDE, se, none, sel, false, &"single_enemy"],
		[P.WIDE_OR_FLAT, sp, se, sel, false, &"flat"],
		[P.SAVED_PRESET, sp, se, sel, false, &"default"],
		[P.ATTACKER, p1, e1, sel, true, &"player_1"],
		[P.ATTACKER, e2, p1, sel, true, &"enemy_2"],
		[P.DEFENDER, p1, e1, sel, true, &"enemy_1"],
		[P.DEFENDER, p1, p2, P.TARGET_ALLY, true, &"player_2"],
		[P.DEFENDER, p1, e1, P.TARGET_ALL_ADJACENT, true, &"wide"],
		[P.DEFENDER, p1, none, P.TARGET_ALL, true, &"wide"],
		[P.DEFENDER, p1, e1, P.TARGET_ADJACENT_FOES, true, &"enemy_1"],
		[P.DEFENDER, p2, none, P.TARGET_USER_SIDE, true, &"single_player"],
		[P.ATTACKER_SLOT, p1, e1, sel, true, &"player_1"],
		[P.ATTACKER_SLOT, p2, e1, sel, true, &"player_2"],
		[P.ATTACKER_SLOT, e1, p1, sel, true, &"default"],
		[P.ATTACKER_SLOT, e2, p1, sel, true, &"default"],
		[P.DEFENDER_SLOT, e1, p2, sel, true, &"player_2"],
		[P.DEFENDER_SLOT, p1, e2, sel, true, &"default"],
		[P.WIDE, p1, e1, sel, true, &"wide"],
		[P.WIDE_OR_FLAT, p1, e1, sel, true, &"wide"],
		[P.ATTACKER_SIDE, p1, none, sel, true, &"wide"],
		[P.ATTACKER_SIDE, e1, none, sel, true, &"single_enemy"],
	]
	for case: Array in cases:
		var got: StringName = TBattleCameraPresets.resolve(int(case[0]), int(case[1]), int(case[2]), int(case[3]), bool(case[4]))
		check_eq(got, case[5] as StringName, "preset %d attacker %d defender %d target %d %s" % [case[0], case[1], case[2], case[3], "doubles" if case[4] else "singles"])
	check_eq(TBattleCameraPresets.resolve(P.SAVED_PRESET, sp, se, sel, false, true), &"saved", "preset 13 with a saved camera")
	check_eq(TBattleCameraPresets.target_of("allAdjacentFoes"), P.TARGET_ADJACENT_FOES, "Showdown target allAdjacentFoes")
	check_eq(TBattleCameraPresets.target_of("allySide"), P.TARGET_USER_SIDE, "Showdown target allySide")


func _test_data() -> void:
	var data: Dictionary = (load(CAMERA_DIR + "camera_tracks.json") as JSON).data
	var moves: Dictionary = data["moves"]
	check(moves.size() >= 559, "every Gen 5 move has a B2W2 track (%d)" % moves.size())
	var work_up: Array = moves["workup"]["ops"]
	check_eq(work_up[0], ["p", 1.0, 9.0, 16.0, 0.0, 8.0], "Work Up starts on the attacker over 16 frames, brake 8")
	var presets: Array[int] = []
	for op: Array in work_up:
		if str(op[0]) == "p":
			presets.append(int(op[2]))
	check_eq(presets, [9, 8], "Work Up: attacker, then default")
	check(not moves.has("torchsong"), "Gen 9 moves have no B2W2 track")
	check_eq(str((data["targets"] as Dictionary)["torchsong"]), "normal", "targets cover newer moves")
	check((moves["fly"]["entries"] as Array).size() == 2, "Fly has its charge and strike variants")
	var shots: TBattleCameraShots = load(CAMERA_DIR + "camera_shots.tres") as TBattleCameraShots
	check(shots != null and shots.singles.size() == 3 and shots.doubles.size() == 8, "shots for singles and doubles")
	var enemy: TBattleCameraFrame = shots.frame(1, &"single_enemy")
	check(enemy != null and absf(enemy.zoom - 1.5) < 0.02, "singles enemy shot zooms about x1.50 (got %.3f)" % (enemy.zoom if enemy != null else 0.0))
	var player: TBattleCameraFrame = shots.frame(1, &"single_player")
	check(player != null and absf(player.zoom - 0.88) < 0.02, "singles player shot about x0.88")
	var wide: TBattleCameraFrame = shots.frame(2, &"wide")
	check(wide != null and wide.zoom > 0.65 and wide.zoom < 0.8, "wide shot between x0.65 and x0.80")
	check(shots.frame(1, &"default").focus.is_equal_approx(Vector2(320.0, 180.0)) and is_equal_approx(shots.frame(1, &"default").zoom, 1.0), "default shot is the saved stage")


func _rig(lines: PackedStringArray, fixture: String = "", speed: float = 0.0) -> Rig:
	var rig: Rig = Rig.new()
	rig.viewport = SubViewport.new()
	rig.viewport.size = Vector2i(640, 360)
	root.add_child(rig.viewport)
	rig.scene = _original_camera(packed.instantiate() as TBattleScene)
	rig.viewport.add_child(rig.scene)
	rig.scene.presenter.speed = speed
	rig.scene.camera.shot_started.connect(rig.on_shot)
	rig.scene.presenter.effects.effect_started.connect(rig.on_effect)
	rig.scene.presenter.message_shown.connect(rig.on_message)
	rig.scene.presenter.animation_started.connect(rig.on_animation)
	rig.scene.presenter.animation_finished.connect(rig.on_animation_end)
	if not fixture.is_empty():
		rig.client = TSceneScriptClient.from_fixture(FIXTURES + fixture + ".scene.json", "p1")
	else:
		rig.client = TSceneScriptClient.new()
		rig.client.side = "p1"
		rig.client.format = "gen9doublescustomgame" if lines.has("|gametype|doubles") else "gen9customgame"
		rig.client.steps.append({"events": Array(lines)})
	rig.scene.bind(rig.client)
	rig.client.start()
	return rig


func _free(rig: Rig) -> void:
	rig.viewport.queue_free()
	await process_frame
	await process_frame


func _count(entries: PackedStringArray, value: String) -> int:
	var n: int = 0
	for entry: String in entries:
		if entry == value:
			n += 1
	return n


func _shots(entries: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: String in entries:
		if entry.begins_with("shot:"):
			out.append(entry.substr(5))
	return out


func _test_editor_framing() -> void:
	var scene: TBattleScene = _original_camera(packed.instantiate() as TBattleScene)
	var stage: Node2D = scene.get_node("Stage") as Node2D
	check(stage.position == Vector2.ZERO and stage.scale == Vector2.ONE, "the saved stage is the default framing")
	check(scene.camera != null and scene.camera.stage == stage, "the camera moves the Stage node")
	check(not scene.get_node("Ui/Hud").is_ancestor_of(stage) and not stage.is_ancestor_of(scene.get_node("Ui/Hud")), "the HUD is not under the stage")
	check(scene.get_node("Ui") is CanvasLayer and scene.get_node("Ui/Hud").get_rect() == Rect2(0, 0, 640, 360), "the HUD is a 640x360 control on its own CanvasLayer")
	scene.free()


func _visible(frame: TBattleCameraFrame) -> Rect2:
	return Rect2(frame.focus - Vector2(320.0, 180.0) / frame.zoom, Vector2(640.0, 360.0) / frame.zoom)


func _covers(outer: Rect2, inner: Rect2) -> bool:
	return outer.grow(0.01).encloses(inner)


func _test_backdrop_coverage() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = _original_camera(packed.instantiate() as TBattleScene)
	viewport.add_child(scene)
	await process_frame
	var art: Rect2 = Rect2()
	for name: String in ["Sky", "Ground"]:
		var sprite: Sprite2D = scene.get_node("Stage/" + name) as Sprite2D
		var rect: Rect2 = Rect2(sprite.position, sprite.texture.get_size() * sprite.scale)
		art = rect if not art.has_area() else art.merge(rect)
	var camera: TBattleCamera = scene.camera
	check(_covers(art, camera.bounds), "the camera bounds are covered by the backdrop and ground")
	var data: Dictionary = (load(CAMERA_DIR + "camera_tracks.json") as JSON).data
	var effects: Dictionary = data["effects"]
	for layout: TBattleLayout in scene.layouts:
		camera.setup(layout)
		var size: String = "singles" if layout.per_side <= 1 else "doubles"
		var names: Array[StringName] = TBattleCameraRig.SINGLES_SHOTS if layout.per_side <= 1 else TBattleCameraRig.DOUBLES_SHOTS
		for shot: StringName in names:
			var frame: TBattleCameraFrame = camera.frame(shot)
			check(_covers(camera.bounds, _visible(frame)), "%s %s: the screen is covered by the backdrop" % [size, shot])
		for key: String in effects:
			for op: Array in (effects[key] as Dictionary)["ops"]:
				if str(op[0]) == "m" and int(op[1]) == 1:
					var frame: TBattleCameraFrame = camera.rig.frame_for(Vector3(op[2], op[3], op[4]), Vector3(op[5], op[6], op[7]))
					check(_covers(camera.bounds, _visible(frame)), "%s %s: the screen is covered by the backdrop" % [size, key])
		camera.mover.cut(Vector3(-3000.0, 2500.0, 0.2))
		camera.step_ticks(1)
		var stage: Node2D = camera.stage
		var seen: Rect2 = Rect2(-stage.position / stage.scale.x, Vector2(640.0, 360.0) / stage.scale.x)
		check(_covers(camera.bounds, seen), "%s: a camera move beyond the art is held at its edge" % size)
		camera.setup(layout)
	viewport.queue_free()
	await process_frame


## B2W2's foe close-ups leave the player's Pokémon off screen (`sCamPosSingleEnemy`...): the slots
## B2W2's camera would not show fade out over the camera's move and come back with the default.
func _test_out_of_view() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = _original_camera(packed.instantiate() as TBattleScene)
	viewport.add_child(scene)
	await process_frame
	var camera: TBattleCamera = scene.camera
	camera.speed = 1.0
	for layout: TBattleLayout in scene.layouts:
		camera.setup(layout)
		var size: String = "singles" if layout.per_side <= 1 else "doubles"
		var near: Array[TBattleSlot] = []
		var far: Array[TBattleSlot] = []
		for slot: TBattleSlot in layout.slots():
			(near if slot.near else far).append(slot)
		for index: int in camera.rig.anchors.size():
			var name_text: String = "%s anchor %d" % [size, index]
			check(camera.in_view(TBattleCameraRig.shot_pos_target(TBattleCameraRig.SHOT_DEFAULT), index), name_text + " is seen by the default camera")
			check(camera.in_view(TBattleCameraRig.shot_pos_target(TBattleCameraRig.SHOT_WIDE), index), name_text + " is seen by the wide camera")
		var foe_shot: StringName = TBattleCameraRig.SHOT_SINGLE_ENEMY if layout.per_side <= 1 else TBattleCameraRig.SHOT_ENEMY_1
		for index: int in camera.rig.anchors.size():
			var foe_side: bool = index % 2 == 1
			check_eq(camera.in_view(TBattleCameraRig.shot_pos_target(foe_shot), index), foe_side, "%s anchor %d on the foe close-up" % [size, index])
		camera.focus(far[0])
		camera.step_ticks(120)
		for slot: TBattleSlot in near:
			check(slot.modulate.a < 0.01, "%s: the near Pokémon is hidden on the foe's focus" % size)
		for slot: TBattleSlot in far:
			check(slot.modulate.a > 0.99, "%s: the foes stay on their focus" % size)
		camera.release()
		camera.step_ticks(120)
		for slot: TBattleSlot in layout.slots():
			check(slot.modulate.a > 0.99, "%s: every Pokémon is back on the default framing" % size)
		camera.hide_out_of_view = false
		camera.focus(far[0])
		camera.step_ticks(120)
		check(near[0].modulate.a > 0.99, "%s: hide_out_of_view off keeps the near Pokémon" % size)
		camera.release()
		camera.step_ticks(120)
		camera.hide_out_of_view = true
	viewport.queue_free()
	await process_frame


func _test_work_up_singles() -> void:
	var rig: Rig = _rig(SINGLES_LINES)
	for i: int in 3:
		await process_frame
	var scene: TBattleScene = rig.scene
	var work_up: PackedStringArray = rig.slice("used\nWork Up")
	check_eq(_shots(work_up), PackedStringArray(["single_player", "default"]), "Work Up: one camera excursion, to the attacker and back")
	check_eq(_count(work_up, "fx:move"), 1, "Work Up: one move animation")
	check_eq(_count(work_up, "fx:stat_up"), 1, "Work Up: the stat-up effect plays once")
	var stat_messages: int = 0
	for entry: String in work_up:
		if entry.begins_with("msg:") and entry.contains("rose"):
			stat_messages += 1
	check_eq(stat_messages, 2, "Work Up: two stat messages")
	var after_move: int = work_up.find("fx:stat_up")
	var shots_after: int = 0
	for i: int in range(after_move, work_up.size()):
		if work_up[i].begins_with("shot:"):
			shots_after += 1
	check_eq(shots_after, 0, "Work Up: the stat-up effect moves no camera in singles")
	var smash: PackedStringArray = rig.slice("used\nShell Smash")
	check_eq(_count(smash, "fx:stat_down"), 1, "Shell Smash: one stat-down effect")
	check_eq(_count(smash, "fx:stat_up"), 1, "Shell Smash: one stat-up effect")
	check_eq(_shots(smash), PackedStringArray(["single_player", "default"]), "Shell Smash: one excursion")
	var tackle: PackedStringArray = rig.slice("used\nTackle")
	check_eq(_shots(tackle), PackedStringArray(["single_player", "default"]), "the foe's Tackle frames its defender (the player's Pokémon)")
	var growl: PackedStringArray = rig.slice("used\nGrowl")
	check_eq(_count(growl, "fx:stat_down"), 1, "Growl in singles: one stat-down effect")
	check(rig.ui_hidden_on_shot.size() >= 8, "shots recorded (%d)" % rig.ui_hidden_on_shot.size())
	check(not rig.ui_hidden_on_shot.has(false), "every HP box and the message box are hidden while a move animation plays")
	var shown: bool = true
	for value: bool in rig.ui_shown_on_stat:
		shown = shown and value
	check(shown and rig.ui_shown_on_stat.size() >= 3, "stat effects leave the UI visible")
	check(scene.message_box.is_visible_in_tree() and scene.layout.hud.visible, "the UI is back after the animations")
	check(scene.camera.is_at_default() and not scene.camera.is_processing(), "camera at rest on the default framing")
	await _free(rig)


func _test_doubles_growl() -> void:
	var rig: Rig = _rig(DOUBLES_LINES)
	for i: int in 3:
		await process_frame
	var by_charizard: PackedStringArray = rig.slice("Charizard used\nGrowl")
	check_eq(_count(by_charizard, "fx:stat_down"), 2, "Growl in doubles: one stat-down effect per foe")
	check_eq(_shots(by_charizard), PackedStringArray(["enemy_2", "default", "player_1", "default", "player_2", "default"]), "doubles: Growl frames its user (growl.s: preset 9), each player's stat effect frames its slot (15 -> 17)")
	var by_lucario: PackedStringArray = rig.slice("Lucario used\nGrowl")
	check_eq(_count(by_lucario, "fx:stat_down"), 2, "Lucario's Growl: one effect per foe")
	check_eq(_shots(by_lucario), PackedStringArray(["player_1", "default"]), "doubles: foe slots' stat effects stay on the default framing")
	check(rig.scene.camera.is_at_default(), "doubles camera back at default")
	await _free(rig)


func _test_fallback_and_faint_rules() -> void:
	var rig: Rig = _rig(PackedStringArray(), "singles_001")
	var scene: TBattleScene = rig.scene
	var faint_box_hidden: Array[bool] = []
	var switch_box_hidden: Array[bool] = []
	var switch_out_box_shown: Array[bool] = []
	var after_switch_shown: Array[bool] = []
	var on_effect: Callable = func(effect: StringName, slot: TBattleSlot) -> void:
		if slot == null or slot.hp_box == null:
			return
		if effect == &"faint":
			faint_box_hidden.append(not slot.hp_box.visible)
		elif effect == &"switch_in":
			switch_box_hidden.append(not slot.hp_box.visible)
		elif effect == &"switch_out":
			switch_out_box_shown.append(slot.hp_box.visible)
	var on_played: Callable = func(event: TBattleEvent) -> void:
		if event.type == "switch" or event.type == "drag":
			var slot: TBattleSlot = scene.slot_for(TBattleState.position_of(event.actor))
			if slot != null and slot.hp_box != null:
				after_switch_shown.append(slot.hp_box.visible)
	scene.presenter.effects.effect_started.connect(on_effect)
	scene.presenter.event_played.connect(on_played)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	var index: int = 0
	while not scene.ended and index < rig.client.expected_choices.size():
		if not await driver.settle():
			break
		if scene.ended:
			break
		driver.perform(rig.client.expected_choices[index])
		index += 1
	await driver.settle()
	check(not faint_box_hidden.is_empty() and not faint_box_hidden.has(false), "faint: the HP box goes before the faint effect (%d)" % faint_box_hidden.size())
	check(not switch_box_hidden.is_empty() and not switch_box_hidden.has(false), "switch-in: the HP box is hidden during the entrance")
	check(not after_switch_shown.is_empty() and not after_switch_shown.has(false), "switch-in: the HP box shows after the effect")
	check(not switch_out_box_shown.has(false), "switch-out: the HP box stays until the Pokémon has left")
	var torch: PackedStringArray = rig.slice("used\nTorch Song")
	check(not torch.is_empty(), "singles_001 uses Torch Song")
	if not torch.is_empty():
		check_eq(_shots(torch).slice(0, 2), PackedStringArray(["single_enemy", "default"]), "a move without a B2W2 track uses the fallback: defender and back")
	check(rig.ui_hidden_on_shot.size() > 10 and not rig.ui_hidden_on_shot.has(false), "the UI is hidden at every move shot of a whole battle")
	await _free(rig)


func _test_command_menu_doubles() -> void:
	var rig: Rig = _rig(PackedStringArray(), "doubles_001")
	var scene: TBattleScene = rig.scene
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	await driver.settle()
	driver.perform(rig.client.expected_choices[0])
	check(await driver.settle(), "doubles: the command menu opens")
	var camera: TBattleCamera = scene.camera
	var stage: Node2D = camera.stage
	check(scene.command_menu.visible and camera.camera_saved, "command select: the camera pans to the active Pokémon and saves (0x240)")
	check(is_equal_approx(stage.scale.x, 1.0), "command select: no zoom while the menu is over the stage (%.3f)" % stage.scale.x)
	check(is_zero_approx(stage.position.x) and is_zero_approx(stage.position.y), "command select in doubles: the stage stays put, so no near Pokémon slides under the HP boxes")
	var near: TBattleSlot = scene.slot_for("p1a")
	var far: TBattleSlot = scene.slot_for("p2a")
	check(is_equal_approx(near.scale.x * stage.scale.x, 1.0), "command select: sprites keep their size (flat)")
	scene.command_menu.fight_button.pressed.emit()
	check(scene.move_menu.visible, "move menu open")
	var wide: TBattleCameraFrame = camera.rig.shot_frame(&"wide")
	check(absf(stage.scale.x - wide.zoom) < 0.001, "doubles move menu: wide (0x244)")
	check(absf(near.scale.x * stage.scale.x - TBattleCamera.WIDE_SCALE_PLAYER) < 0.001, "wide move menu: player sprites at 0.65")
	check(absf(far.scale.x * stage.scale.x - TBattleCamera.WIDE_SCALE_FOE) < 0.001, "wide move menu: foe sprites at 0.725")
	check(scene.slot_for("p1a").hp_box.is_visible_in_tree(), "the HUD stays while choosing")
	var hud_before: Vector2 = scene.slot_for("p1a").hp_box.global_position
	scene.move_menu.back_button.pressed.emit()
	check(scene.command_menu.visible and is_equal_approx(stage.scale.x, 1.0) and is_zero_approx(stage.position.x), "back to the command menu: default framing in doubles")
	camera.menu_zoom_in = true
	camera.step_ticks(2)
	check(stage.scale.x > 1.0 and stage.scale.x < 1.2, "with menu_zoom_in, B2W2's slight zoom (%.3f)" % stage.scale.x)
	camera.menu_zoom_in = false
	check(scene.slot_for("p1a").hp_box.global_position == hud_before, "the HUD never moves with the camera")
	driver.perform(rig.client.expected_choices[1])
	check(camera.is_at_default(), "after choosing: back to the default framing (0x236)")
	check(is_equal_approx(near.scale.x, 1.0) and is_equal_approx(far.scale.x, 1.0), "sprite scale reset")
	var spread_shots: Array[bool] = [false]
	var on_shot: Callable = func(shot: StringName) -> void:
		if shot == &"wide":
			spread_shots[0] = true
	camera.shot_started.connect(on_shot)
	var index: int = 2
	while not scene.ended and index < rig.client.expected_choices.size():
		if not await driver.settle():
			break
		if scene.ended:
			break
		driver.perform(rig.client.expected_choices[index])
		index += 1
	check(spread_shots[0], "doubles: a spread move goes wide")
	await _free(rig)


func _test_idle_wander() -> void:
	var rig: Rig = _rig(PackedStringArray(), "singles_001")
	var scene: TBattleScene = rig.scene
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	await driver.settle()
	driver.perform(rig.client.expected_choices[0])
	await driver.settle()
	var camera: TBattleCamera = scene.camera
	camera.speed = 1.0
	var saved: Vector3 = camera.mover.state()
	check(camera.camera_saved, "singles command select saved (0x23f)")
	var singles_stage: Node2D = camera.stage
	check(not is_zero_approx(singles_stage.position.x) and is_equal_approx(singles_stage.scale.x, 1.0), "singles command select: the sideways pan stays, without zoom (x %.1f, zoom %.3f)" % [singles_stage.position.x, singles_stage.scale.x])
	camera.step_ticks(camera.idle_ticks - 1)
	check(camera.mover.state() == saved and not camera.mover.is_moving(), "no wander before 900 ticks")
	camera.step_ticks(3)
	check(camera.mover.is_moving(), "the idle wander starts after 900 ticks")
	camera.step_ticks(2000)
	check(camera.mover.is_moving() or camera.is_busy(), "the wander keeps going while the menu stays open")
	camera.menu_changed()
	camera.move_menu()
	check(camera.mover.is_moving() and camera._idle_on, "wander_through_menus: the menus leave the wander going")
	camera.leave_menu()
	check(not camera._idle_on and not camera._idle_playing and camera.is_busy(), "the choice ends the wander and plays 0x236 back to the default framing")
	camera.step_ticks(60)
	check(camera.is_at_default() and not camera.is_busy(), "after the choice the camera rests on the default framing, where a move's animation starts")
	camera.command_select(scene.slot_for("p1a"))
	camera.step_ticks(camera.idle_ticks + 50)
	check(camera._idle_playing, "a new command menu wanders again")
	camera.play_effect("stat_up", scene.slot_for("p1a"))
	check(not camera._idle_on and not camera.mover.flags & TBattleCameraMover.GLIDE, "a camera effect ends the wander")
	camera.speed = 0.0
	camera.step_ticks(200)
	camera.wander_through_menus = false
	camera.command_select(scene.slot_for("p1a"))
	camera.speed = 1.0
	camera.step_ticks(camera.idle_ticks + 50)
	camera.speed = 0.0
	driver.perform(rig.client.expected_choices[1])
	check(camera.is_at_default(), "wander_through_menus off: leaving the menu returns to the default framing")
	camera.wander_through_menus = true
	camera.set_process(false)
	await _free(rig)


func _test_idle_wander_smooth() -> void:
	check_eq(TBattleCamera.b2w2_ticks(16, 0, 8), 25, "B2W2 move length with brake: 2 * frames - brake + 1")
	check_eq(TBattleCamera.b2w2_ticks(16, 0, 0), 16, "B2W2 move length without brake")
	check_eq(TBattleCamera.b2w2_ticks(10, 1, 0), 20, "B2W2 move length with a wait between steps")
	var glide: TBattleCameraMover = TBattleCameraMover.new()
	glide.cut(Vector3(0.0, 0.0, 1.0))
	glide.glide_to(Vector3(100.0, 0.0, 1.0), 10)
	var steps: PackedFloat64Array = PackedFloat64Array()
	var last: float = 0.0
	for i: int in 10:
		glide.tick()
		steps.append(glide.state().x - last)
		last = glide.state().x
	check(not glide.is_moving() and is_equal_approx(glide.state().x, 100.0), "glide: ends on its goal after its ticks")
	check(steps[0] < steps[4] and steps[9] < steps[5], "glide: eases in and out (%s)" % [steps])
	var rig: Rig = _rig(PackedStringArray(), "doubles_001")
	var scene: TBattleScene = rig.scene
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	await driver.settle()
	driver.perform(rig.client.expected_choices[0])
	await driver.settle()
	var camera: TBattleCamera = scene.camera
	var stage: Node2D = camera.stage
	camera.speed = 1.0
	var rest: Vector2 = stage.position
	camera.step_ticks(camera.idle_ticks + 1)
	var glided: bool = false
	var biggest_step: float = 0.0
	var farthest: float = 0.0
	var before: Vector2 = stage.position
	for i: int in 400:
		camera.step_ticks(1)
		glided = glided or camera.mover.flags & TBattleCameraMover.GLIDE != 0
		biggest_step = maxf(biggest_step, stage.position.distance_to(before))
		farthest = maxf(farthest, stage.position.distance_to(rest))
		before = stage.position
	check(glided, "doubles idle: the wander glides")
	check(farthest > 20.0, "doubles idle: the wander sweeps the stage although the menu framing stays put (%.1f px)" % farthest)
	check(biggest_step < 12.0, "doubles idle: no jump between ticks (%.2f px)" % biggest_step)
	camera.wander_through_menus = false
	camera.menu_changed()
	camera.wander_through_menus = true
	biggest_step = 0.0
	before = stage.position
	for i: int in camera.wander_release + 1:
		camera.step_ticks(1)
		biggest_step = maxf(biggest_step, stage.position.distance_to(before))
		before = stage.position
	check(biggest_step < 0.25 * farthest + 4.0, "cut wander: eases back instead of jumping (%.2f px a tick)" % biggest_step)
	var state: Vector3 = camera.mover.state()
	check(camera._shown(state).is_equal_approx(camera._limited(state)) and is_equal_approx(stage.position.x, rest.x * stage.scale.x + 320.0 * (1.0 - stage.scale.x)), "cut wander: back inside the doubles menu framing (centred, no zoom in)")
	camera.wander_smooth = false
	camera.step_ticks(camera.idle_ticks + 1)
	check(camera.mover.flags & TBattleCameraMover.GLIDE == 0, "wander_smooth off: B2W2's linear steps")
	camera.wander_smooth = true
	camera.speed = 0.0
	camera.set_process(false)
	await _free(rig)


func _test_timed_rest() -> void:
	var rig: Rig = _rig(SINGLES_LINES, "", 6.0)
	var scene: TBattleScene = rig.scene
	var hidden_seen: Array[bool] = [false]
	var on_shot: Callable = func(_shot: StringName) -> void:
		hidden_seen[0] = hidden_seen[0] or not scene.layout.hud.visible
	scene.camera.shot_started.connect(on_shot)
	var frames: int = 0
	while (scene.presenter.is_busy() or not rig.client.remaining_steps() == 0) and frames < 4000:
		await process_frame
		frames += 1
	await process_frame
	check(not scene.presenter.is_busy(), "timed: every event played (%d frames)" % frames)
	check(hidden_seen[0], "timed: the HUD hides during move shots")
	check_eq(_shots(rig.slice("used\nWork Up")), PackedStringArray(["single_player", "default"]), "timed: Work Up zooms once")
	check(scene.camera.is_at_default(), "timed: the camera ends on the default framing")
	check(not scene.camera.is_processing(), "timed: the camera does not process at rest")
	var objects: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	for i: int in 30:
		await process_frame
	check_eq(int(Performance.get_monitor(Performance.OBJECT_COUNT)), objects, "nothing is allocated while the camera rests")
	check(scene.message_box.visible and scene.layout.hud.visible, "timed: the UI is back")
	await _free(rig)


## These checks are about B2W2's camera itself (its zoom and the sides' sizes), so they turn off the
## 1:1 pixel art mode the game uses.
func _original_camera(scene: TBattleScene) -> TBattleScene:
	if scene != null and scene.camera != null:
		scene.camera.pixel_perfect = false
	return scene


func _test_pixel_perfect() -> void:
	var rig: Rig = _rig(PackedStringArray([]))
	rig.scene.camera.pixel_perfect = true
	rig.scene.camera.move_menu()
	for i: int in 90:
		await process_frame
	check(rig.scene.camera.stage.scale.is_equal_approx(Vector2.ONE), "pixel perfect: the camera never zooms the stage (%s)" % rig.scene.camera.stage.scale)
	var sizes_one: bool = true
	for layout: TBattleLayout in rig.scene.layouts:
		for slot: TBattleSlot in layout.slots():
			sizes_one = sizes_one and slot.scale.is_equal_approx(Vector2.ONE)
	check(sizes_one, "pixel perfect: nor resizes a side")
	await _free(rig)
