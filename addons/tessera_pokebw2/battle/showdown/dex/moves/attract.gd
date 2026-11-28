extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((not ((((pokemon.gender == "M")) and ((source.gender == "F"))))) and (not ((((pokemon.gender == "F")) and ((source.gender == "M")))))):
		battle.debug("incompatible gender")
		return false
	if not (JS.truthy(battle.runEvent("Attract", pokemon, source))):
		battle.debug("Attract event failed")
		return false
	if (JS.getp(effect, "name") == "Cute Charm"):
		battle.add("-start", pokemon, "Attract", "[from] ability: Cute Charm", ("[of] " + JS.string(source)))
	elif (JS.getp(effect, "name") == "Destiny Knot"):
		battle.add("-start", pokemon, "Attract", "[from] item: Destiny Knot", ("[of] " + JS.string(source)))
	else:
		battle.add("-start", pokemon, "Attract")
	return null

func condition__on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(battle.effectState, "source"))) and (not (JS.truthy(JS.getp(JS.getp(battle.effectState, "source"), "isActive")))))) and (JS.truthy(JS.getp(pokemon.volatiles, "attract")))):
		battle.debug(("Removing Attract volatile on " + JS.string(pokemon)))
		pokemon.removeVolatile("attract")
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	battle.add("-activate", pokemon, "move: Attract", ("[of] " + JS.string(JS.getp(battle.effectState, "source"))))
	if battle.randomChance(1, 2):
		battle.add("cant", pokemon, "Attract")
		return false
	return null

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Attract", "[silent]")
	return null

func on_try_immunity(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	return (((((target.gender == "M")) and ((source.gender == "F")))) or ((((target.gender == "F")) and ((source.gender == "M")))))
