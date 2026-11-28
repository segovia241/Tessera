extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_type(battle: Variant, types: Variant = null, pokemon: Variant = null) -> Variant:
	if ((pokemon.transformed) or ((((not JS.seq(pokemon.ability, "rkssystem"))) and ((JS.to_num(battle.gen) >= 8))))):
		return types
	var type: Variant = "Normal"
	if JS.seq(pokemon.ability, "rkssystem"):
		type = JS.getp(pokemon.getItem(), "onMemory")
		if not (type):
			type = "Normal"
	return [type]
