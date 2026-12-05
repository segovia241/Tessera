extends TTest
## Move animations as scenes, imported by `tools/pokebw2/import_move_animations.py`: Black 2 /
## White 2's Flamethrower and Ember (`TBw2MoveAnimation`) and Pokémon Essentials' Ember
## (`TSkyMoveAnimation`, kept as `ember_sky.tscn`: battles play B2W2's).

const EVS: String = "||85,85,85,85,85,85||||"
const FOE: String = "Blissey||leftovers|naturalcure|softboiled" + EVS + "100|"
const BW2_DIR: String = "res://addons/tessera_pokebw2/battle/animations/bw2/moves/"
const SKY_DIR: String = "res://addons/tessera_pokebw2/battle/animations/sky/moves/"


func run() -> void:
	_test_scenes()
	_test_projection()
	await _test_battle()
	await _test_two_turns()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no battle is left open")


func _methods(animation: Animation) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for track: int in animation.get_track_count():
		if animation.track_get_type(track) != Animation.TYPE_METHOD:
			continue
		for key: int in animation.track_get_key_count(track):
			names.append(String(animation.method_track_get_name(track, key)))
	return names


func _test_scenes() -> void:
	var flamethrower: TBw2MoveAnimation = (load(BW2_DIR + "flamethrower.tscn") as PackedScene).instantiate() as TBw2MoveAnimation
	check(flamethrower != null, "flamethrower: a TBw2MoveAnimation scene")
	var player: AnimationPlayer = flamethrower.animation_player()
	check(player != null and player.has_animation(&"variant_0"), "flamethrower: its AnimationPlayer has variant_0")
	var names: PackedStringArray = _methods(player.get_animation(&"variant_0"))
	for method: String in names:
		check(flamethrower.has_method(method), "flamethrower: the scene has the method of its key (%s)" % method)
	check_eq(names.count("camera_preset"), 3, "flamethrower: three camera moves")
	check_eq(names.count("emit_moving") + names.count("emit"), 4, "flamethrower: four emitters")
	check_eq(names.count("sound"), 6, "flamethrower: six sounds")
	check_eq(names.count("wait_for"), 3, "flamethrower: three waits")
	check(names.has("mon_move") and names.has("mon_fade") and names.has("stage_fade") and names.has("sound_slide"), "flamethrower: the target shakes and fades, the stage fades, a sound slides")
	check(not names.has("note"), "flamethrower: every command of the script is played")
	flamethrower.free()
	var ember: TSkyMoveAnimation = (load(SKY_DIR + "ember_sky.tscn") as PackedScene).instantiate() as TSkyMoveAnimation
	check(ember != null, "ember: a TSkyMoveAnimation scene")
	var ember_player: AnimationPlayer = ember.animation_player()
	var play: Animation = ember_player.get_animation(&"play")
	check(play != null and is_equal_approx(play.length, 0.75), "ember: 15 frames at 20 a second")
	var cell: TSkyCell = ember.get_node_or_null(^"Cells/Cell2/Sprite") as TSkyCell
	check(cell != null and cell.texture != null and cell.hframes == 5, "ember: its cel is a sprite of the sheet, 5 patterns a row")
	check(cell != null and cell.blend == 1 and cell.focus == 3 and cell.material != null, "ember: the cel is additive and follows the user-target line")
	check_eq(_methods(play), PackedStringArray(["sound"]), "ember: one sound key")
	check(play.find_track(^"Cells/Cell2/Sprite:position", Animation.TYPE_VALUE) >= 0 and play.find_track(^"Cells/Cell2/Sprite:frame", Animation.TYPE_VALUE) >= 0, "ember: position and frame are tracks of the cel")
	ember.free()
	var dirs: PackedStringArray = PackedStringArray([SKY_DIR, BW2_DIR])
	check(TBattleMoveAnimation.find(dirs, "flamethrower", false) != null and TBattleMoveAnimation.find(dirs, "ember", true) != null and TBattleMoveAnimation.find(dirs, "embersky", false) == null, "find: scenes by move id")
	check(TBattleMoveAnimation.find(dirs, "nosuchmove", false) == null, "find: null for a move without a scene")


func _test_projection() -> void:
	var near: Vector3 = TBw2Projection.screen(TBw2Projection.place_world(0))
	var far: Vector3 = TBw2Projection.screen(TBw2Projection.place_world(1))
	check(near.x < 0.0 and near.y > 0.0 and far.x > 0.0 and far.y < near.y, "projection: the player's Pokémon is down on the left, the foe's up on the right")
	check(near.z > far.z * 1.8 and near.z < far.z * 2.4, "projection: a unit by the player is about twice one by the foe (%.1f and %.1f)" % [near.z, far.z])


func _test_battle() -> void:
	var packed: PackedScene = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 4.0
	var user: String = "Charizard||leftovers|blaze|flamethrower,ember" + EVS + "100|"
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(user, FOE, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	session.start()
	var seen: Dictionary[String, bool] = {}
	var scaled: bool = false
	var particles: int = 0
	var fade: float = 0.0
	var tinted: bool = false
	var shaken: bool = false
	var camera_moved: bool = false
	var cel_shown: bool = false
	var cel_between: bool = false
	var choices: int = 0
	var limit: int = Time.get_ticks_msec() + 90000
	while choices < 3 and not scene.ended and Time.get_ticks_msec() < limit:
		await process_frame
		var slot: TBattleSlot = scene.slot_for("p1a")
		var foe: TBattleSlot = scene.slot_for("p2a")
		if slot != null and foe != null:
			for child: Node in slot.get_parent().get_children():
				var bw2: TBw2MoveAnimation = child as TBw2MoveAnimation
				if bw2 != null and not bw2.is_queued_for_deletion() and bw2.user == slot and bw2.move_id == "ember":
					seen["bw2_ember"] = true
					scaled = scaled or not foe.sprite.scale.is_equal_approx(foe.full_scale())
				elif bw2 != null and not bw2.is_queued_for_deletion() and bw2.user == slot:
					seen["bw2"] = true
					particles = maxi(particles, bw2.particle_count())
					fade = maxf(fade, bw2.stage_fade_color().a)
					tinted = tinted or foe.sprite.material != null
					shaken = shaken or not foe.sprite.position.is_equal_approx(foe.rest_position)
					camera_moved = camera_moved or (scene.camera != null and not scene.camera.is_at_default())
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
			else:
				choices += 1
				if choices <= 2:
					driver.perform("move %d" % choices)
	check(seen.get("bw2", false), "battle: Flamethrower plays its B2W2 scene")
	check(particles > 5, "battle: Flamethrower emits particles (%d at most)" % particles)
	check(fade > 0.5, "battle: the stage fades towards red (%.2f)" % fade)
	check(tinted and shaken, "battle: the target is tinted and shaken")
	check(camera_moved, "battle: the animation moves the camera")
	check(seen.get("bw2_ember", false) and scaled, "battle: Ember plays its B2W2 scene and squashes the target")
	var started: PackedStringArray = PackedStringArray()
	var note_started: Callable = func(id: String) -> void: started.append(id)
	scene.presenter.animation_started.connect(note_started)
	var missed: Array[TBattleEvent] = [TBattleEvent.parse("|move|p1a: Charizard|Ember|p2a: Foe|[miss]"), TBattleEvent.parse("|-miss|p1a: Charizard|p2a: Foe")]
	scene.presenter.enqueue(missed)
	limit = Time.get_ticks_msec() + 20000
	await process_frame
	while scene.presenter.is_busy() and Time.get_ticks_msec() < limit:
		await process_frame
	check(started.is_empty(), "battle: a move that misses plays no animation (%s)" % ", ".join(started))
	var hit: Array[TBattleEvent] = [TBattleEvent.parse("|move|p1a: Charizard|Ember|p2a: Foe")]
	scene.presenter.enqueue(hit)
	limit = Time.get_ticks_msec() + 20000
	await process_frame
	while scene.presenter.is_busy() and Time.get_ticks_msec() < limit:
		await process_frame
	check(started.has("ember"), "battle: the same move plays it when it hits")
	started.clear()
	var popup_seen: Array[String] = []
	var absorbed: Array[TBattleEvent] = [TBattleEvent.parse("|move|p1a: Charizard|Ember|p2a: Blissey"), TBattleEvent.parse("|-heal|p2a: Blissey|100/100|[from] ability: Flash Fire|[of] p1a: Charizard")]
	scene.presenter.enqueue(absorbed)
	limit = Time.get_ticks_msec() + 20000
	await process_frame
	while scene.presenter.is_busy() and Time.get_ticks_msec() < limit:
		for child: Node in scene.get_node("Ui/Hud").get_children():
			var popup: TBattleAbilityPopup = child as TBattleAbilityPopup
			if popup != null and popup.visible and not popup_seen.has(popup.showing):
				popup_seen.append(popup.showing)
		await process_frame
	check(started.is_empty(), "battle: a move the target's ability takes plays no animation (%s)" % ", ".join(started))
	check(popup_seen.has("p2a|Flash Fire"), "battle: the ability's pop-up is shown for its Pokémon (%s)" % ", ".join(popup_seen))
	var holder: TBattleState.Mon = scene.presenter.state.mon_of("p2a: Blissey")
	var attacker: TBattleState.Mon = scene.presenter.state.mon_of("p1a: Charizard")
	check(holder != null and holder.ability == "Flash Fire", "battle: the pop-up's ability is the one the info screen knows (%s)" % (holder.ability if holder != null else "none"))
	check(attacker != null and attacker.ability != "Flash Fire", "battle: the attacker (the line's [of]) does not take it")
	scene.presenter.animation_started.disconnect(note_started)
	var user_slot: TBattleSlot = scene.slot_for("p1a")
	var foe_slot: TBattleSlot = scene.slot_for("p2a")
	if user_slot != null and foe_slot != null:
		var sky: TSkyMoveAnimation = (load(SKY_DIR + "ember_sky.tscn") as PackedScene).instantiate() as TSkyMoveAnimation
		user_slot.get_parent().add_child(sky)
		sky.setup(user_slot, foe_slot, scene.camera, "ember", 2.0)
		var over: Array[bool] = [false]
		sky.finished.connect(func() -> void: over[0] = true)
		sky.play()
		var cell: TSkyCell = sky.get_node_or_null(^"Cells/Cell2/Sprite") as TSkyCell
		var frames: int = 0
		while not over[0] and frames < 600:
			if cell != null and cell.visible:
				cel_shown = true
				var at: Vector2 = cell.global_position
				var from: Vector2 = user_slot.global_position
				var to: Vector2 = foe_slot.global_position
				cel_between = cel_between or (at.x > from.x - 40.0 and at.x < to.x + 40.0 and at.y < from.y + 10.0 and at.y > to.y - 200.0)
			frames += 1
			await process_frame
		check(over[0], "sky: Essentials' Ember plays to its end")
		check(cel_shown and cel_between, "sky: Ember's cel shows between the user and the target")
		await process_frame
		var left: int = 0
		for child: Node in user_slot.get_parent().get_children():
			if (child is TBattleMoveAnimation or child.name == &"MoveFade" or child.name == &"MoveBehind") and not child.is_queued_for_deletion():
				left += 1
		check_eq(left, 0, "battle: the animations leave nothing in the layout")
		check(foe_slot.sprite.material == null and foe_slot.sprite.position.is_equal_approx(foe_slot.rest_position), "battle: the target is left as it was")
	client.forfeit()
	limit = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < limit and (not scene.ended or session.has_thread()):
		await process_frame
	session.close()
	viewport.queue_free()


## Dig: the user sinks into the ground (cut at its feet), stays out of sight until it strikes and
## its second turn is not asked for.
func _test_two_turns() -> void:
	var packed: PackedScene = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 4.0
	var user: String = "Charizard||leftovers|blaze|dig" + EVS + "100|"
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(user, FOE, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	session.start()
	var sunk: float = 0.0
	var hidden: bool = false
	var back: bool = false
	var asked_hidden: bool = false
	var hidden_at_request: bool = false
	var choices: int = 0
	var limit: int = Time.get_ticks_msec() + 90000
	while not back and not scene.ended and Time.get_ticks_msec() < limit:
		await process_frame
		var slot: TBattleSlot = scene.slot_for("p1a")
		if slot != null:
			var sprite: TAnimatedSpeciesSprite = slot.sprite as TAnimatedSpeciesSprite
			if sprite != null:
				sunk = maxf(sunk, sprite.sunk)
			if hidden and not slot.gone and not scene.presenter.is_busy():
				back = true
			hidden = hidden or slot.gone
			hidden_at_request = hidden_at_request or (slot.gone and client.last_request != null and client.last_request.kind == TBattleRequest.Kind.MOVE
					and not client.last_request.active.is_empty() and client.last_request.active[0].is_locked())
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
			elif scene.command_menu.visible:
				asked_hidden = asked_hidden or (slot != null and slot.gone)
				choices += 1
				driver.perform("move 1")
	check(sunk > 4.0, "two turns: Dig sinks the user into the ground (%.1f px cut)" % sunk)
	check(hidden and hidden_at_request, "two turns: the user is out of sight while it is held to Dig")
	check(not asked_hidden, "two turns: the held turn opens no menu")
	check(back, "two turns: the user is shown again once it has struck")
	var gone_slot: TBattleSlot = scene.slot_for("p1a")
	var shown_sprite: TAnimatedSpeciesSprite = gone_slot.sprite as TAnimatedSpeciesSprite if gone_slot != null else null
	check(shown_sprite != null and shown_sprite.visible and is_zero_approx(shown_sprite.sunk), "two turns: nothing of it stays cut")
	client.forfeit()
	limit = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < limit and (not scene.ended or session.has_thread()):
		await process_frame
	session.close()
	viewport.queue_free()
