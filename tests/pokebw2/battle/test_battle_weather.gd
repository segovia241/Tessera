extends TTest

const EVS: String = "||85,85,85,85,85,85||||"
const FOE: String = "Blissey||leftovers|naturalcure|softboiled" + EVS + "100|"


func run() -> void:
	await _test_damage()
	await _test_scene()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no battle is left open")


func _mon(species: String, item: String, ability: String) -> String:
	return "%s||%s|%s|sandstorm,hail,raindance,sunnyday,snowscape%s100|" % [species, item, ability, EVS]


## One turn: the Pokémon sets the weather with `move` and the turn ends. Returns its own damage
## line from the weather ("" when it took none).
func _hurt(species: String, item: String, ability: String, move: int, weather: String, label: String) -> String:
	var result: TBattleScriptRun = await TBattleScriptRun.play(self, _mon(species, item, ability), FOE, PackedStringArray(["move %d" % move]))
	check(result.done and result.rejected.is_empty(), label + ": the battle plays")
	check(result.index_of("|-weather|" + weather) >= 0, label + ": the weather started (%s)" % weather)
	var at: int = result.index_of("|-damage|p1a: %s|" % species)
	if at < 0:
		return ""
	return result.lines[at]


func _check_sixteenth(line: String, weather: String, label: String) -> void:
	check(line.ends_with("|[from] " + weather), label + ": hurt by the weather (%s)" % line)
	var hp: PackedStringArray = line.get_slice("|", 3).split("/")
	if hp.size() != 2:
		check(false, label + ": exact HP in its own damage line (%s)" % line)
		return
	var left: int = hp[0].to_int()
	var full: int = hp[1].get_slice(" ", 0).to_int()
	check_eq(full - left, maxi(1, full / 16), label + ": loses 1/16 of its HP (%d of %d)" % [full - left, full])


func _test_damage() -> void:
	var sand_hurt: Array[Array] = [["Blissey", "Normal"], ["Charizard", "Fire / Flying"], ["Glaceon", "Ice"], ["Gyarados", "Water / Flying"]]
	for entry: Array in sand_hurt:
		var label: String = "sandstorm, %s (%s)" % [entry[0], entry[1]]
		_check_sixteenth(await _hurt(String(entry[0]), "", "pressure", 1, "Sandstorm", label), "Sandstorm", label)
	var sand_safe: Array[Array] = [["Tyranitar", "Rock / Dark"], ["Garchomp", "Dragon / Ground"], ["Scizor", "Bug / Steel"], ["Skarmory", "Steel / Flying"], ["Golem", "Rock / Ground"]]
	for entry: Array in sand_safe:
		var label: String = "sandstorm, %s (%s)" % [entry[0], entry[1]]
		check_eq(await _hurt(String(entry[0]), "", "pressure", 1, "Sandstorm", label), "", label + ": immune by its type")
	var hail_hurt: Array[Array] = [["Blissey", "Normal"], ["Tyranitar", "Rock / Dark"], ["Scizor", "Bug / Steel"], ["Garchomp", "Dragon / Ground"]]
	for entry: Array in hail_hurt:
		var label: String = "hail, %s (%s)" % [entry[0], entry[1]]
		_check_sixteenth(await _hurt(String(entry[0]), "", "pressure", 2, "Hail", label), "Hail", label)
	var hail_safe: Array[Array] = [["Glaceon", "Ice"], ["Lapras", "Water / Ice"], ["Mamoswine", "Ice / Ground"]]
	for entry: Array in hail_safe:
		var label: String = "hail, %s (%s)" % [entry[0], entry[1]]
		check_eq(await _hurt(String(entry[0]), "", "pressure", 2, "Hail", label), "", label + ": immune by its type")
	var by_ability: Array[Array] = [["magicguard", 1, "Sandstorm"], ["overcoat", 1, "Sandstorm"], ["sandveil", 1, "Sandstorm"], ["sandrush", 1, "Sandstorm"], ["sandforce", 1, "Sandstorm"],
		["magicguard", 2, "Hail"], ["overcoat", 2, "Hail"], ["icebody", 2, "Hail"], ["snowcloak", 2, "Hail"]]
	for entry: Array in by_ability:
		var label: String = "%s, Blissey with %s" % [String(entry[2]).to_lower(), entry[0]]
		check_eq(await _hurt("Blissey", "", String(entry[0]), int(entry[1]), String(entry[2]), label), "", label + ": protected by its ability")
	check_eq(await _hurt("Blissey", "safetygoggles", "pressure", 1, "Sandstorm", "sandstorm, goggles"), "", "sandstorm, Blissey with Safety Goggles: protected by its item")
	check_eq(await _hurt("Blissey", "safetygoggles", "pressure", 2, "Hail", "hail, goggles"), "", "hail, Blissey with Safety Goggles: protected by its item")
	var harmless: Array[Array] = [[3, "RainDance", "rain"], [4, "SunnyDay", "sun"], [5, "Snowscape", "snow"]]
	for entry: Array in harmless:
		var label: String = "%s, Blissey" % entry[2]
		check_eq(await _hurt("Blissey", "", "pressure", int(entry[0]), String(entry[1]), label), "", label + ": this weather hurts nobody")
	var both: TBattleScriptRun = await TBattleScriptRun.play(self, _mon("Tyranitar", "", "pressure"), FOE, PackedStringArray(["move 1"]))
	var foe_line: int = both.index_of("|-damage|p2a: Blissey|")
	check(foe_line >= 0 and both.lines[foe_line].ends_with("|[from] Sandstorm"), "sandstorm: the other side's Blissey is hurt while Tyranitar is not")
	check(foe_line > both.index_of("|move|p1a: Tyranitar|Sandstorm") and foe_line < both.index_of("|turn|2"), "sandstorm: the damage comes at the end of the turn")


## The four B2W2 weather effects in the scene, one per turn: each plays its effect (particles,
## stage fade) before its message and leaves nothing behind.
func _test_scene() -> void:
	var packed: PackedScene = load("res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn") as PackedScene
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = packed.instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 8.0
	var caster: String = "Castform||leftovers|forecast|raindance,sunnyday,sandstorm,hail" + EVS + "100|"
	var session: TBattleSession = TBattleSession.new(TBattleSetup.vs_ai(caster, FOE, TBattleBackend.SINGLES, "Nate", "Rival"))
	var client: TBattleLocalClient = session.client("p1")
	scene.bind(client)
	var driver: TSceneDriver = TSceneDriver.new(self, scene)
	session.start()
	var played: PackedStringArray = PackedStringArray()
	var particles: Dictionary[String, int] = {}
	var fades: Dictionary[String, float] = {}
	var tinted: Dictionary[String, bool] = {}
	var message_during: Dictionary[String, bool] = {}
	var texts: Dictionary[String, String] = {"rain": "It started to rain!", "sun": "The sunlight turned harsh!", "sandstorm": "A sandstorm kicked up!", "hail": "It started to hail!"}
	var choices: int = 0
	var limit: int = Time.get_ticks_msec() + 90000
	while choices < 5 and not scene.ended and Time.get_ticks_msec() < limit:
		await process_frame
		var slot: TBattleSlot = scene.slot_for("p1a")
		if slot != null:
			for child: Node in slot.get_parent().get_children():
				var player: TBw2EffectPlayer = child as TBw2EffectPlayer
				if player == null or player.is_queued_for_deletion():
					continue
				var id: String = player.effect_id
				if not texts.has(id):
					continue
				var first: bool = not played.has(id)
				if first or played[played.size() - 1] != id:
					played.append(id)
				particles[id] = maxi(particles.get(id, 0), player.particle_count())
				fades[id] = maxf(fades.get(id, 0.0), player.stage_fade().a)
				tinted[id] = tinted.get(id, false) or slot.sprite.material != null
				var text: String = texts.get(id, "")
				if first:
					message_during[id] = scene.presenter.messages.has(text)
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
			else:
				choices += 1
				if choices <= 4:
					driver.perform("move %d" % choices)
	check_eq(played, PackedStringArray(["rain", "sun", "sandstorm", "hail"]), "scene: each weather plays its effect, in order (the Leftovers heal and the upkeep replays aside)")
	var mapped: Dictionary[String, String] = scene.presenter.effects.weather_effects
	check(mapped.get("snowscape", "") == "hail" and mapped.get("primordialsea", "") == "rain" and mapped.get("desolateland", "") == "sun", "scene: snow, heavy rain and harsh sun reuse hail, rain and sun")
	check(not mapped.has("deltastream"), "scene: strong winds have no effect of their own")
	for id: String in ["rain", "sun", "sandstorm", "hail"]:
		check(particles.get(id, 0) > 0, "scene: %s shows particles (%d at most)" % [id, particles.get(id, 0)])
		check(not message_during.get(id, true), "scene: %s plays before its message" % id)
		check(scene.presenter.messages.has(texts[id]), "scene: %s message shown" % id)
	check(is_equal_approx(fades.get("rain", 0.0), 10.0 / 16.0) and is_equal_approx(fades.get("hail", 0.0), 10.0 / 16.0), "scene: rain and hail darken the stage to 10/16")
	check(is_equal_approx(fades.get("sun", 0.0), 6.0 / 16.0) and is_equal_approx(fades.get("sandstorm", 0.0), 6.0 / 16.0), "scene: sun and sandstorm tint the stage to 6/16")
	check(tinted.get("sun", false) and tinted.get("sandstorm", false), "scene: sun and sandstorm tint the Pokémon too")
	check(not tinted.get("rain", true) and not tinted.get("hail", true), "scene: rain and hail leave the Pokémon alone")
	check(scene.presenter.messages.has("The sandstorm is raging."), "scene: upkeep message, with no effect of its own")
	var near: TBattleSlot = scene.slot_for("p1a")
	var left: int = 0
	for child: Node in near.get_parent().get_children():
		if (child is TBw2EffectPlayer or String(child.name).begins_with("EffectFade")) and not child.is_queued_for_deletion():
			left += 1
	check_eq(left, 0, "scene: no effect node or fade layer left")
	check(near.sprite.material == null and scene.slot_for("p2a").sprite.material == null, "scene: the Pokémon keep no tint")
	client.forfeit()
	limit = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < limit and (not scene.ended or session.has_thread()):
		await process_frame
	session.close()
	viewport.queue_free()
	await process_frame
	await process_frame
