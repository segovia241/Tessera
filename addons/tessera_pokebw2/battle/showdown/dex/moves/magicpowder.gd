extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if (((JS.join(target.getTypes()) == "Psychic")) or (not (target.setType("Psychic")))):
		return false
	battle.add("-start", target, "typechange", "Psychic")
	return null
