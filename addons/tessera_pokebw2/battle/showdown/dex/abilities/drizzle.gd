extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, source: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(source.species, "id"), "kyogre")) and (JS.seq(source.item, "blueorb"))):
		return null
	battle.field.setWeather("raindance")
	return null
