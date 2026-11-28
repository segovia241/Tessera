extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func damage_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	return (target.getUndynamaxedHP() - pokemon.hp)

func on_try_immunity(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	return (JS.to_num(pokemon.hp) < JS.to_num(target.hp))
