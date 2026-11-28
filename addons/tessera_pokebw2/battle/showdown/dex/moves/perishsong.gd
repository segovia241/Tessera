extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit_field(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var result: Variant = false
	var message: Variant = false
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(battle.runEvent("Invulnerability", pokemon, source, move), false):
			battle.add("-miss", source, pokemon)
			result = true
		elif JS.is_null(battle.runEvent("TryHit", pokemon, source, move)):
			result = true
		elif not (JS.truthy(JS.getp(pokemon.volatiles, "perishsong"))):
			pokemon.addVolatile("perishsong")
			battle.add("-start", pokemon, "perish3", "[silent]")
			result = true
			message = true
	if not (result):
		return false
	if message:
		battle.add("-fieldactivate", "move: Perish Song")
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-start", target, "perish0")
	target.faint()
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	var duration: Variant = JS.getp(JS.getp(pokemon.volatiles, "perishsong"), "duration")
	battle.add("-start", pokemon, ("perish" + JS.string(duration)))
	return null
