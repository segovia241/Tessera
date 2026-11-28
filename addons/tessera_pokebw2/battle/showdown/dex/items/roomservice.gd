extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (pokemon.ignoringItem())) and (battle.field.getPseudoWeather("trickroom"))):
		pokemon.useItem()
	return null

func on_any_pseudo_weather_change(battle: Variant) -> Variant:
	var pokemon: Variant = JS.getp(battle.effectState, "target")
	if battle.field.getPseudoWeather("trickroom"):
		JS.call_method(pokemon, "useItem", [pokemon])
	return null
