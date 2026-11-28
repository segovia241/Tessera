extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-activate", source, "ability: Persistent", "[move] Wonder Room")
		return 7
	return 5

func condition__on_modify_move(battle: Variant, move: Variant = null, source: Variant = null, target: Variant = null) -> Variant:
	if not (JS.getp(move, "overrideOffensiveStat")):
		return null
	var statAndBoosts: Variant = JS.getp(move, "overrideOffensiveStat")
	if not (JS.includes(["def", "spd"], statAndBoosts)):
		return null
	JS.setp(move, "overrideOffensiveStat", ("spd" if (statAndBoosts == "def") else "def"))
	battle.hint((JS.getp(move, "name") + " uses " + ("" if (statAndBoosts == "def") else "Sp. ") + "Def boosts when Wonder Room is active."))
	return null

func condition__on_field_start(battle: Variant, field: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-fieldstart", "move: Wonder Room", ("[of] " + JS.string(source)), "[persistent]")
	else:
		battle.add("-fieldstart", "move: Wonder Room", ("[of] " + JS.string(source)))
	return null

func condition__on_field_restart(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.field.removePseudoWeather("wonderroom")
	return null

func condition__on_field_end(battle: Variant) -> Variant:
	battle.add("-fieldend", "move: Wonder Room")
	return null
