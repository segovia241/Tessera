extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((null if JS.nullish(move) else JS.getp(move, "type")) == "Flying")) and (JS.seq(pokemon.hp, pokemon.maxhp))):
		return (priority + 1)
	return null
