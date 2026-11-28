extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if battle.field.getPseudoWeather("Gravity"):
		battle.attrLastMove("[still]")
		battle.add("cant", source, "move: Gravity", move)
		return JS.NULL
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.includes(["Diglett", "Dugtrio", "Palossand", "Sandygast"], JS.getp(target.baseSpecies, "baseSpecies"))) or ((JS.getp(target.baseSpecies, "name") == "Gengar-Mega"))):
		battle.add("-immune", target)
		return JS.NULL
	if ((JS.truthy(JS.getp(target.volatiles, "smackdown"))) or (JS.truthy(JS.getp(target.volatiles, "ingrain")))):
		return false
	battle.add("-start", target, "Telekinesis")
	return null

func condition__on_accuracy(battle: Variant, accuracy: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(move)) and (not (JS.getp(move, "ohko")))):
		return true
	return null

func condition__on_immunity(battle: Variant, type: Variant = null) -> Variant:
	if (type == "Ground"):
		return false
	return null

func condition__on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if (JS.getp(pokemon.baseSpecies, "name") == "Gengar-Mega"):
		JS.del(pokemon.volatiles, "telekinesis")
		battle.add("-end", pokemon, "Telekinesis", "[silent]")
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "Telekinesis")
	return null
