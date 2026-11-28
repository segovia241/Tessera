extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2)):
		return battle.chainModify(0.5)
	return null

func on_modify_sp_a(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2)):
		return battle.chainModify(0.5)
	return null
