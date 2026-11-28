extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_use_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	if (not JS.seq(pokemon, JS.getp(battle.effectState, "target"))):
		return null
	pokemon.addVolatile("unburden")
	return null

func on_take_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("unburden")
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.call_method(pokemon, "removeVolatile", ["unburden"])
	return null

func condition__on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if ((not (JS.truthy(pokemon.item))) and (not (pokemon.ignoringAbility()))):
		return battle.chainModify(2)
	return null
