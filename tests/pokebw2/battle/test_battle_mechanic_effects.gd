extends TTest

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const SPEED: float = 8.0

var packed: PackedScene
var viewport: SubViewport
var scene: TBattleScene
var client: TSceneScriptClient
var driver: TSceneDriver
var badge_at_call: bool = false
var badge_at_message: bool = false
var mega_effect_at_call: bool = false
var phases: Array[StringName] = []
var ball_frames: int = 0


func run() -> void:
	packed = load(SCENE_PATH) as PackedScene
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	await _test_mega()
	await _test_foe_mega()
	await _test_dynamax()
	for i: int in 4:
		await process_frame
	check_eq(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), orphans_before, "no orphan nodes after freeing every scene")


func _open(fixture: String, seat: String) -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	scene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 0.0
	client = TSceneScriptClient.from_fixture(FIXTURES + fixture + ".scene.json", seat)
	scene.bind(client)
	client.start()
	driver = TSceneDriver.new(self, scene)
	await driver.settle()
	driver.perform("default")
	await driver.settle()
	scene.presenter.speed = SPEED


func _close() -> void:
	viewport.queue_free()
	await process_frame
	await process_frame


func _settle(seconds: float = 30.0) -> bool:
	var limit: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < limit:
		await process_frame
		if scene.ended or (scene.is_choosing() and not scene.presenter.is_busy()):
			return true
	return false


func _near() -> TBattleSlot:
	return scene.slot_for("p1a" if client.side == "p1" else "p2a")


func _far() -> TBattleSlot:
	return scene.slot_for("p2a" if client.side == "p1" else "p1a")


func _effects_in(slot: TBattleSlot) -> Array[TBattleMechanicEffect]:
	var found: Array[TBattleMechanicEffect] = []
	for child: Node in slot.get_parent().get_children():
		var effect: TBattleMechanicEffect = child as TBattleMechanicEffect
		if effect != null and not effect.is_queued_for_deletion():
			found.append(effect)
	return found


func _layers_in(slot: TBattleSlot) -> int:
	var count: int = 0
	for child: Node in slot.get_parent().get_children():
		if String(child.name).begins_with("Effect") and not child.is_queued_for_deletion():
			count += 1
	return count


func _index_of(messages: PackedStringArray, part: String) -> int:
	for i: int in messages.size():
		if messages[i].contains(part):
			return i
	return -1


func _on_mega_message(text: String) -> void:
	var box: TBattleHpBox = _near().hp_box
	if text.contains("Surpass evolution"):
		badge_at_call = box.mega_badge.visible
		mega_effect_at_call = not _effects_in(_near()).is_empty()
	elif text.contains("has Mega Evolved!"):
		badge_at_message = box.mega_badge.visible


func _test_mega() -> void:
	await _open("mech_mega_abomasite", "p1")
	var slot: TBattleSlot = _near()
	scene.presenter.message_shown.connect(_on_mega_message)
	driver.perform("move 1 mega")
	check(await _settle(), "mega: the turn ends")
	var messages: PackedStringArray = scene.presenter.messages
	var call_1: int = _index_of(messages, "Heed the call of my heart")
	var call_2: int = _index_of(messages, "Surpass evolution")
	var done: int = _index_of(messages, "has Mega Evolved!")
	check(call_1 >= 0 and call_1 < call_2 and call_2 < done, "mega: the trainer's lines come before the Mega Evolution")
	check_eq(_index_of(messages, "is reacting to its Mega Stone"), -1, "mega: no reaction line on the own side")
	check(not badge_at_call and not mega_effect_at_call, "mega: no badge and no effect while the trainer speaks")
	check(badge_at_message, "mega: badge shown once it has Mega Evolved")
	check(slot.mon != null and slot.mon.mega and slot.mon.species.ends_with("-Mega"), "mega: Mega form shown")
	check(_effects_in(slot).is_empty(), "mega: effect freed")
	await process_frame
	check_eq(_layers_in(slot), 0, "mega: layers freed")
	check(slot.sprite.material == null, "mega: silhouette material removed")
	check(slot.sprite.visible and slot.sprite.scale.is_equal_approx(slot.full_scale()), "mega: sprite at rest")
	check(_far().modulate.is_equal_approx(Color.WHITE), "mega: the other Pokémon is lit again")
	check_eq(scene.message_box.get_parent().find_children("*", "TBattleCutin", true, false).size(), 0, "mega: cut-in freed")
	await _close()


func _test_foe_mega() -> void:
	await _open("mech_mega_abomasite", "p2")
	driver.perform("move 1")
	check(await _settle(), "foe mega: the turn ends")
	var messages: PackedStringArray = scene.presenter.messages
	var react: int = _index_of(messages, "is reacting to its Mega Stone!")
	var done: int = _index_of(messages, "has Mega Evolved!")
	check(react >= 0 and react < done, "foe mega: reaction line before the Mega Evolution")
	check_eq(_index_of(messages, "Heed the call of my heart"), -1, "foe mega: no trainer lines")
	check(_effects_in(_far()).is_empty(), "foe mega: effect freed")
	check(_far().sprite.material == null and _near().modulate.is_equal_approx(Color.WHITE), "foe mega: stage restored")
	await _close()


func _on_dynamax_effect(effect: StringName, slot: TBattleSlot) -> void:
	if effect == &"dynamax":
		_watch.call_deferred(slot)


func _watch(slot: TBattleSlot) -> void:
	while is_instance_valid(slot):
		var running: Array[TBattleMechanicEffect] = _effects_in(slot)
		if running.is_empty():
			return
		var effect: TBattleDynamaxEffect = running[0] as TBattleDynamaxEffect
		if effect == null:
			return
		if phases.is_empty() or phases[phases.size() - 1] != effect.phase():
			phases.append(effect.phase())
		if effect.phase() == TBattleDynamaxEffect.PHASE_CHARGE and effect._ball != null:
			ball_frames = effect._ball.hframes
		if effect.phase() == TBattleDynamaxEffect.PHASE_AURA:
			return
		await process_frame


func _test_dynamax() -> void:
	await _open("mech_dynamax_gen8", "p1")
	var slot: TBattleSlot = _near()
	scene.presenter.effects.effect_started.connect(_on_dynamax_effect)
	driver.perform("move 1 dynamax")
	check(await _settle(), "dynamax: the turn ends")
	var messages: PackedStringArray = scene.presenter.messages
	var call_1: int = _index_of(messages, "The Dynamax Band is gathering")
	var call_2: int = _index_of(messages, "Gigantamax!")
	var done: int = _index_of(messages, "Dynamaxed!")
	check(call_1 >= 0 and call_1 < call_2 and call_2 < done, "dynamax: the trainer's lines come before the Dynamax")
	var expected: Array[StringName] = [TBattleDynamaxEffect.PHASE_DARKEN, TBattleDynamaxEffect.PHASE_RECALL, TBattleDynamaxEffect.PHASE_CHARGE, TBattleDynamaxEffect.PHASE_THROW, TBattleDynamaxEffect.PHASE_GIANT, TBattleDynamaxEffect.PHASE_SETTLE, TBattleDynamaxEffect.PHASE_AURA]
	check_eq(phases, expected, "dynamax: every phase in order")
	check_eq(ball_frames, 8, "dynamax: one Ball from the eight-frame sheet")
	var running: Array[TBattleMechanicEffect] = _effects_in(slot)
	check_eq(running.size(), 1, "dynamax: the effect stays as the aura")
	var aura: TBattleDynamaxEffect = running[0] as TBattleDynamaxEffect if not running.is_empty() else null
	if aura != null:
		for i: int in 20:
			await process_frame
		check(aura.gigantamax and aura.aura_on() and aura.clouds_visible() > 0, "dynamax: Gigantamax aura and clouds on")
		check(is_equal_approx(aura.cloud_scale(), aura.aura_clouds), "dynamax: small clouds while it lasts")
		check(aura.bolts_seen() > 0, "dynamax: bolts between the clouds")
		check(not is_instance_valid(aura._ball), "dynamax: Ball freed")
	check(is_equal_approx(slot.size_factor, scene.presenter.effects.dynamax_scale), "dynamax: giant size")
	check(slot.form_species.ends_with("-Gmax"), "dynamax: Gigantamax form shown")
	check(slot.sprite.visible and slot.sprite.material == null and slot.sprite.scale.is_equal_approx(slot.full_scale()), "dynamax: sprite at rest, giant")
	check(_far().modulate.is_equal_approx(Color.WHITE), "dynamax: the other Pokémon is lit again")
	check(slot.hp_box.dynamax_badge.visible, "dynamax: badge shown")
	var turns: int = 0
	while turns < 6 and not scene.ended and slot.size_factor > 1.0:
		driver.perform("move 1")
		check(await _settle(), "dynamax: turn %d ends" % (turns + 2))
		turns += 1
	check(_index_of(scene.presenter.messages, "returned to its normal size!") >= 0 or scene.ended, "dynamax: it ends")
	await process_frame
	await process_frame
	check(_effects_in(slot).is_empty(), "dynamax: effect freed when it ends")
	check_eq(_layers_in(slot), 0, "dynamax: layers freed")
	if not slot.is_empty():
		check(is_equal_approx(slot.size_factor, 1.0) and slot.form_species.is_empty(), "dynamax: normal size and form again")
		check(slot.sprite.material == null, "dynamax: silhouette material removed")
	await _close()
