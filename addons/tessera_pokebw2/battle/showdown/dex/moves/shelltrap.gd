extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func priority_charge_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("shelltrap")
	return null

func on_try_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (JS.truthy((null if JS.nullish(JS.getp(pokemon.volatiles, "shelltrap")) else JS.getp(JS.getp(pokemon.volatiles, "shelltrap"), "gotHit")))):
		battle.attrLastMove("[still]")
		battle.add("cant", pokemon, "Shell Trap", "Shell Trap")
		return JS.NULL
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singleturn", pokemon, "move: Shell Trap")
	return null

func condition__on_hit(battle: Variant, pokemon: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((not (pokemon.isAlly(source))) and ((JS.getp(move, "category") == "Physical"))):
		JS.setp(battle.effectState, "gotHit", true)
		var action: Variant = battle.queue.willMove(pokemon)
		if JS.truthy(action):
			battle.queue.prioritizeAction(action)
	return null
