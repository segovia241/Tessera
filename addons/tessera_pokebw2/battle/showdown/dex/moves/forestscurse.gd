extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if target.hasType("Grass"):
		return false
	if not (target.addType("Grass")):
		return false
	battle.add("-start", target, "typeadd", "Grass", "[from] move: Forest's Curse")
	return null
