extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singlemove", pokemon, "Rage")
	return null

func condition__on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((not JS.seq(target, source))) and ((not (JS.getp(move, "category") == "Status")))):
		battle.boost({"atk": 1})
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.debug("removing Rage before attack")
	pokemon.removeVolatile("rage")
	return null
