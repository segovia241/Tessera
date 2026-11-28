extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if (JS.getp(source.species, "name") == "Hoopa-Unbound"):
		return null
	battle.hint("Only a Pokemon whose form is Hoopa Unbound can use this move.")
	if (JS.getp(source.species, "name") == "Hoopa"):
		battle.attrLastMove("[still]")
		battle.add("-fail", source, "move: Hyperspace Fury", "[forme]")
		return JS.NULL
	battle.attrLastMove("[still]")
	battle.add("-fail", source, "move: Hyperspace Fury")
	return JS.NULL
