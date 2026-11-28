extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var factor: Variant = 0.5
	var _sw1: Variant = pokemon.effectiveWeather(null, true)
	if JS.seq(_sw1, "sunnyday") or JS.seq(_sw1, "desolateland"):
		factor = 0.667
	elif JS.seq(_sw1, "raindance") or JS.seq(_sw1, "primordialsea") or JS.seq(_sw1, "sandstorm") or JS.seq(_sw1, "hail") or JS.seq(_sw1, "snowscape"):
		factor = 0.25
	var success: Variant = (not not (JS.truthy(battle.heal(battle.modify(pokemon.maxhp, factor)))))
	if not (success):
		battle.add("-fail", pokemon, "heal")
		return battle.NOT_FAIL
	return success
