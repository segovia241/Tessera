extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasItem("icyrock")):
		return 8
	return 5

func on_modify_def(battle: Variant, def: Variant = null, pokemon: Variant = null) -> Variant:
	if ((pokemon.hasType("Ice")) and (JS.seq(pokemon.effectiveWeather(), "snowscape"))):
		return battle.modify(def, 1.5)
	return null

func on_field_start(battle: Variant, field: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Ability"):
		if (JS.to_num(battle.gen) <= 5):
			JS.setp(battle.effectState, "duration", 0)
		battle.add("-weather", "Snowscape", ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-weather", "Snowscape")
	return null

func on_field_residual(battle: Variant) -> Variant:
	battle.add("-weather", "Snowscape", "[upkeep]")
	if battle.field.isWeather("snowscape"):
		battle.eachEvent("Weather")
	return null

func on_field_end(battle: Variant) -> Variant:
	battle.add("-weather", "none")
	return null
