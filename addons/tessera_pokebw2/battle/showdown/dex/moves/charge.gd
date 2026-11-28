extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.truthy(effect)) and (JS.includes(["Electromorphosis", "Wind Power"], JS.getp(effect, "name")))):
		battle.add("-start", pokemon, "Charge", JS.getp(battle.activeMove, "name"), ("[from] ability: " + JS.getp(effect, "name")))
	else:
		battle.add("-start", pokemon, "Charge")
	return null

func condition__on_restart(battle: Variant, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.truthy(effect)) and (JS.includes(["Electromorphosis", "Wind Power"], JS.getp(effect, "name")))):
		battle.add("-start", pokemon, "Charge", JS.getp(battle.activeMove, "name"), ("[from] ability: " + JS.getp(effect, "name")))
	else:
		battle.add("-start", pokemon, "Charge")
	return null

func condition__on_base_power(battle: Variant, basePower: Variant = null, attacker: Variant = null, defender: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Electric"):
		battle.debug("charge boost")
		return battle.chainModify(2)
	return null

func condition__on_move_aborted(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Electric")) and ((not JS.seq(JS.getp(move, "id"), "charge")))):
		pokemon.removeVolatile("charge")
	return null

func condition__on_after_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Electric")) and ((not JS.seq(JS.getp(move, "id"), "charge")))):
		pokemon.removeVolatile("charge")
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Charge", "[silent]")
	return null
