extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if not (JS.truthy(JS.getp(pokemon.volatiles, "commanded"))):
		return null
	var tatsugiri: Variant = JS.getp(JS.getp(pokemon.volatiles, "commanded"), "source")
	if (not JS.seq(JS.getp(JS.getp(tatsugiri, "baseSpecies"), "baseSpecies"), "Tatsugiri")):
		return null
	var _sw1: Variant = JS.getp(JS.getp(tatsugiri, "baseSpecies"), "forme")
	if JS.seq(_sw1, "Droopy"):
		battle.boost({"def": 1}, pokemon, pokemon)
	elif JS.seq(_sw1, "Stretchy"):
		battle.boost({"spe": 1}, pokemon, pokemon)
	else:
		battle.boost({"atk": 1}, pokemon, pokemon)
	return null
