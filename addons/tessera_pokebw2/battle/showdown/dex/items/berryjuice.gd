extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if (JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2)):
		if ((JS.truthy(battle.runEvent("TryHeal", pokemon, JS.NULL, battle.effect, 20))) and (pokemon.useItem())):
			battle.heal(20)
	return null
