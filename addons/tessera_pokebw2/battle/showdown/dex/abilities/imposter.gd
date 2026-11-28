extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	var target: Variant = JS.getp(pokemon.side.foe.active, ((pokemon.side.foe.active.size() - 1) - pokemon.position))
	if target:
		pokemon.transformInto(target, battle.dex.abilities.get_("imposter"))
	return null
