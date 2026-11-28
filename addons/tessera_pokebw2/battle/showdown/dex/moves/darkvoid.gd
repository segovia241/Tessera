extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(source.species, "baseSpecies") == "Darkrai")) or (JS.getp(move, "hasBounced"))):
		return null
	battle.add("-fail", source, "move: Dark Void")
	battle.hint("Only a Pokemon whose form is Darkrai can use this move.")
	return JS.NULL
