extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_move(battle: Variant, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Fire")) and ((not (JS.getp(move, "category") == "Status")))):
		battle.debug("Primordial Sea fire suppress")
		battle.add("-fail", attacker, move, "[from] Primordial Sea")
		battle.attrLastMove("[still]")
		return JS.NULL
	return null

func on_weather_modify_damage(battle: Variant, damage: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (not JS.seq(defender.effectiveWeather(), "primordialsea")):
		return null
	if (JS.getp(move, "type") == "Water"):
		battle.debug("Rain water boost")
		return battle.chainModify(1.5)
	return null

func on_field_start(battle: Variant, field: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	battle.add("-weather", "PrimordialSea", ("[from] ability: " + JS.getp(effect, "name")), ("[of] " + JS.string(source)))
	return null

func on_field_residual(battle: Variant) -> Variant:
	battle.add("-weather", "PrimordialSea", "[upkeep]")
	battle.eachEvent("Weather")
	return null

func on_field_end(battle: Variant) -> Variant:
	battle.add("-weather", "none")
	return null
