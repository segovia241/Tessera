extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_take_item(battle: Variant, item: Variant = null, pokemon: Variant = null, source: Variant = null) -> Variant:
	if not (JS.truthy(battle.activeMove)):
		JS.throw_error(JS.error("Battle.activeMove is null", "Error"))
		return null
	if ((not (JS.truthy(pokemon.hp))) or (JS.seq(pokemon.item, "stickybarb"))):
		return null
	if ((((source) and ((not JS.seq(source, pokemon))))) or (JS.seq(JS.getp(battle.activeMove, "id"), "knockoff"))):
		battle.add("-activate", pokemon, "ability: Sticky Hold")
		return false
	return null
