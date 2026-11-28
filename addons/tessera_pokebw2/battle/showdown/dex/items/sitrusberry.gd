extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if (JS.to_num(pokemon.hp) <= JS.div(pokemon.maxhp, 2)):
		pokemon.eatItem()
	return null

func on_try_eat_item(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	if not (JS.truthy(battle.runEvent("TryHeal", pokemon, JS.NULL, battle.effect, JS.div(pokemon.baseMaxhp, 4)))):
		return false
	return null

func on_eat(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.heal(JS.div(pokemon.baseMaxhp, 4))
	return null
