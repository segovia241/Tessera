extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.field.setWeather("sunnyday"):
		battle.add("-activate", pokemon, "Orichalcum Pulse", "[source]")
	elif battle.field.isWeather("sunnyday"):
		battle.add("-activate", pokemon, "ability: Orichalcum Pulse")
	return null

func on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.includes(["sunnyday", "desolateland"], pokemon.effectiveWeather()):
		battle.debug("Orichalcum boost")
		return battle.chainModify([5461, 4096])
	return null
