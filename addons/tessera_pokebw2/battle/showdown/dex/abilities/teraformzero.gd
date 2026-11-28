extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_terastallization(battle: Variant, pokemon: Variant = null) -> Variant:
	if (not (JS.getp(pokemon.baseSpecies, "name") == "Terapagos-Stellar")):
		return null
	if ((JS.truthy(battle.field.weather)) or (JS.truthy(battle.field.terrain))):
		battle.add("-ability", pokemon, "Teraform Zero")
		battle.field.clearWeather()
		battle.field.clearTerrain()
	return null
