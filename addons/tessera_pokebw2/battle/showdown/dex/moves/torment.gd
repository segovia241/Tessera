extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "dynamax")):
		JS.del(pokemon.volatiles, "torment")
		return false
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "gmaxmeltdown"):
		JS.setp(battle.effectState, "duration", 3)
	battle.add("-start", pokemon, "Torment")
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Torment")
	return null

func condition__on_disable_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.truthy(pokemon.lastMove)) and ((not JS.seq(JS.getp(pokemon.lastMove, "id"), "struggle")))):
		pokemon.disableMove(JS.getp(pokemon.lastMove, "id"))
	return null
