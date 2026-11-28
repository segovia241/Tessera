extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-activate", source, "ability: Persistent", "[move] Magic Room")
		return 7
	return 5

func condition__on_field_start(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-fieldstart", "move: Magic Room", ("[of] " + JS.string(source)), "[persistent]")
	else:
		battle.add("-fieldstart", "move: Magic Room", ("[of] " + JS.string(source)))
	var _it1: Variant = battle.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var mon: Variant = _it1[_i2]
		_i2 += 1
		battle.singleEvent("End", mon.getItem(), mon.itemState, mon)
	return null

func condition__on_field_restart(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.field.removePseudoWeather("magicroom")
	return null

func condition__on_field_end(battle: Variant) -> Variant:
	battle.add("-fieldend", "move: Magic Room", ("[of] " + JS.string(JS.getp(battle.effectState, "source"))))
	return null
