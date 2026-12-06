extends TTest

const FIXTURES: String = "res://tests/pokebw2/battle/fixtures/scene/"
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const SPEED: float = 8.0
const ANIMATED: String = "res://templates/pokebw2/assets/bw2/pokemon/animated"
const LEGENDS_TEAM: String = "Rayquaza||LifeOrb|AirLock|dragondance,extremespeed,earthquake,dragonascent||85,85,85,85,85,85||||100|]Kyogre||BlueOrb|Drizzle|calmmind,icebeam,thunder,surf||85,85,85,85,85,85||||100|]Groudon||RedOrb|Drought|swordsdance,stoneedge,rockpolish,earthquake||85,85,85,85,85,85||||100|"
const WALL_TEAM: String = "Blissey||Leftovers|NaturalCure|softboiled,protect,healbell,lightscreen||85,85,85,85,85,85||||1|"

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
var symbols: PackedStringArray = PackedStringArray()
var symbols_shown: int = 0
var transitions: Array[bool] = []
var heals: int = 0
var red_plate_at_message: bool = false


func run() -> void:
	packed = load(SCENE_PATH) as PackedScene
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	await _test_mega()
	await _test_foe_mega()
	await _test_dynamax()
	await _test_legends()
	await _test_ditto("limber", "groudonprimal", "ditto move")
	await _test_ditto("imposter", "groudon", "ditto imposter")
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
	var react: int = _index_of(messages, "'s Key Stone!")
	var done: int = _index_of(messages, "has Mega Evolved!")
	check(react >= 0 and react < done, "foe mega: the trainer's reaction line before the Mega Evolution")
	check_eq(_index_of(messages, "Heed the call of my heart"), -1, "foe mega: no trainer lines")
	check(_effects_in(_far()).is_empty(), "foe mega: effect freed")
	check(_far().sprite.material == null and _near().modulate.is_equal_approx(Color.WHITE), "foe mega: stage restored")
	await _close()


func _on_dynamax_effect(effect: StringName, slot: TBattleSlot) -> void:
	if effect == &"dynamax":
		_watch.call_deferred(slot)
	elif effect == &"heal":
		heals += 1


func _on_dynamax_message(text: String, plate: TextureRect, red: Texture2D) -> void:
	if text.ends_with("Dynamaxed!"):
		red_plate_at_message = red_plate_at_message or plate.texture == red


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
	var plate: TextureRect = slot.hp_box.get_node("Frame/Plate") as TextureRect
	var own_plate: Texture2D = plate.texture
	var red: ImageTexture = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	slot.hp_box.plate = plate
	slot.hp_box.dynamax_plate_texture = red
	scene.presenter.message_shown.connect(_on_dynamax_message.bind(plate, red))
	var hp_before: int = slot.mon.max_hp if slot.mon != null else 0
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
	check(red_plate_at_message, "dynamax: the box shows its Dynamax plate")
	check(slot.mon != null and slot.mon.max_hp > hp_before, "dynamax: the HP grew")
	check_eq(heals, 0, "dynamax: the HP grows without the heal's effect")
	var turns: int = 0
	while turns < 6 and not scene.ended and slot.giant:
		driver.perform("move 1")
		check(await _settle(), "dynamax: turn %d ends" % (turns + 2))
		turns += 1
	check(_index_of(scene.presenter.messages, "returned to its normal size!") >= 0 or scene.ended, "dynamax: it ends")
	await process_frame
	await process_frame
	check(_effects_in(slot).is_empty(), "dynamax: effect freed when it ends")
	check_eq(heals, 0, "dynamax: no heal effect when it ends either")
	if not slot.is_empty():
		check(plate.texture == own_plate, "dynamax: the box's own plate again")
	check_eq(_layers_in(slot), 0, "dynamax: layers freed")
	if not slot.is_empty():
		check(is_equal_approx(slot.size_factor, 1.0) and slot.form_species.is_empty(), "dynamax: normal size and form again")
		check(slot.sprite.material == null, "dynamax: silhouette material removed")
	await _close()


func _on_legend_effect(effect: StringName, slot: TBattleSlot) -> void:
	if effect == &"mega" or effect == &"primal":
		_watch_symbol.call_deferred(slot)


func _watch_symbol(slot: TBattleSlot) -> void:
	var noted: bool = false
	var shown: bool = false
	while is_instance_valid(slot):
		var running: Array[TBattleMechanicEffect] = _effects_in(slot)
		var effect: TBattleMegaEffect = running[0] as TBattleMegaEffect if not running.is_empty() else null
		if effect == null:
			return
		if not noted:
			noted = true
			symbols.append(effect.symbol_texture.resource_path.get_file() if effect.symbol_texture != null else effect.symbol)
		if not shown and effect.symbol_shown():
			shown = true
			symbols_shown += 1
		await process_frame


func _settle_live(live: TBattleLocalClient) -> bool:
	var limit: int = Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < limit:
		await process_frame
		if scene.ended:
			return true
		if scene.is_choosing() and not scene.presenter.is_busy():
			if live.last_request != null and live.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
				continue
			return true
	return false


func _test_legends() -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	scene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = SPEED
	scene.presenter.effects.effect_started.connect(_on_legend_effect)
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(LEGENDS_TEAM, WALL_TEAM, TBattleBackend.SINGLES, "Nate", "Rival"))
	var live: TBattleLocalClient = session.client("p1")
	scene.bind(live)
	driver = TSceneDriver.new(self, scene)
	session.start()
	check(await _settle_live(live), "legends: first request")
	var slot: TBattleSlot = scene.slot_for("p1a")
	check(slot.sprite.texture.resource_path.begins_with(ANIMATED + "/rayquaza/back"), "legends: Rayquaza's B2W2 sheet")
	var animated: TAnimatedSpeciesSprite = slot.sprite as TAnimatedSpeciesSprite
	check(animated != null and animated.sheet != null and animated.sheet.has_timeline(), "legends: Rayquaza is animated")
	driver.perform("move 1 mega")
	check(await _settle_live(live), "rayquaza: the turn ends")
	var messages: PackedStringArray = scene.presenter.messages
	var wish: int = _index_of(messages, "Nate's fervent wish has reached Rayquaza!")
	var done: int = _index_of(messages, "Rayquaza has Mega Evolved!")
	check(wish >= 0 and wish < done, "rayquaza: the wish line comes before the Mega Evolution")
	check_eq(_index_of(messages, "Heed the call of my heart"), -1, "rayquaza: no Key Stone lines")
	check_eq(_index_of(messages, "is reacting to its Mega Stone"), -1, "rayquaza: no Mega Stone line")
	check(slot.sprite.texture.resource_path.begins_with(ANIMATED + "/rayquazamega/back"), "rayquaza: Mega sheet shown")
	check(slot.hp_box.mega_badge.visible, "rayquaza: badge shown")
	driver.perform("switch 2")
	check(await _settle_live(live), "kyogre: the turn ends")
	check(_index_of(messages, "Kyogre's Primal Reversion!") >= 0, "kyogre: Primal Reversion message")
	check(slot.mon != null and slot.mon.species == "Kyogre-Primal", "kyogre: primal form")
	check(slot.sprite.texture.resource_path.begins_with(ANIMATED + "/kyogreprimal/back"), "kyogre: primal sheet shown")
	driver.perform("switch 3")
	check(await _settle_live(live), "groudon: the turn ends")
	check(_index_of(messages, "Groudon's Primal Reversion!") >= 0, "groudon: Primal Reversion message")
	check(slot.sprite.texture.resource_path.begins_with(ANIMATED + "/groudonprimal/back"), "groudon: primal sheet shown")
	check_eq(symbols, PackedStringArray(["", "icon_primal_kyogre.png", "icon_primal_groudon.png"]), "legends: each one plays its own transition")
	check_eq(symbols_shown, 2, "legends: the primal icons were drawn, none for Rayquaza")
	var calls: int = 0
	for message: String in messages:
		if message.contains("fervent wish"):
			calls += 1
	check_eq(calls, 1, "legends: no trainer line for the Primal Reversions")
	await process_frame
	check(_effects_in(slot).is_empty() and _layers_in(slot) == 0, "legends: effects and layers freed")
	check(slot.sprite.material == null and scene.slot_for("p2a").modulate.is_equal_approx(Color.WHITE), "legends: stage restored")
	live.forfeit()
	var limit: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < limit and (not scene.ended or session.has_thread()):
		await process_frame
	check(scene.ended, "legends: the battle ends on a forfeit")
	session.close()
	await _close()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "legends: no battle is left open")


func _on_ditto_effect(effect: StringName, slot: TBattleSlot) -> void:
	if effect == &"mega" or effect == &"primal":
		transitions.append(slot.near)


## Ditto holding the Red Orb against Groudon holding its own: with Transform it copies the primal
## Groudon, with Imposter (as a lead) the normal one, and its own sprite never plays a transition.
func _test_ditto(ability: String, sheet_id: String, label: String) -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	scene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = SPEED
	transitions.clear()
	scene.presenter.effects.effect_started.connect(_on_ditto_effect)
	var ditto: String = "Ditto||redorb|%s|transform||85,85,85,85,85,85||||100|" % ability
	var groudon: String = "Groudon||redorb|drought|swordsdance||85,85,85,85,85,85||||100|"
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(ditto, groudon, TBattleBackend.SINGLES, "Nate", "Rival"))
	var live: TBattleLocalClient = session.client("p1")
	scene.bind(live)
	driver = TSceneDriver.new(self, scene)
	session.start()
	check(await _settle_live(live), label + ": first request")
	var slot: TBattleSlot = scene.slot_for("p1a")
	if ability == "limber":
		check(slot.sprite.texture.resource_path.begins_with(ANIMATED + "/ditto/back"), label + ": Ditto's own sheet before Transform")
		driver.perform("move 1")
		check(await _settle_live(live), label + ": the turn ends")
	check(slot.sprite.texture.resource_path.begins_with(ANIMATED + "/" + sheet_id + "/back"), label + ": shows the copied form (%s)" % slot.sprite.texture.resource_path)
	check(scene.slot_for("p2a").sprite.texture.resource_path.begins_with(ANIMATED + "/groudonprimal/front"), label + ": Groudon is primal")
	check(_index_of(scene.presenter.messages, "Ditto transformed into Groudon") >= 0, label + ": transform message")
	check_eq(transitions, [false] as Array[bool], label + ": only Groudon plays the Primal Reversion")
	check(not slot.hp_box.mega_badge.visible, label + ": no badge on Ditto")
	check_eq(slot.hp_box.name_label.text, "Ditto", label + ": the HP box still says Ditto")
	live.forfeit()
	var limit: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < limit and (not scene.ended or session.has_thread()):
		await process_frame
	scene.presenter.effects.effect_started.disconnect(_on_ditto_effect)
	session.close()
	await _close()
