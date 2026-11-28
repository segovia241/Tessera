extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var applies: Variant = false
	if ((pokemon.hasType("Flying")) or (pokemon.hasAbility(["levitate", "eelevate"]))):
		applies = true
	if ((((pokemon.hasItem("ironball")) or (JS.truthy(JS.getp(pokemon.volatiles, "ingrain"))))) or (battle.field.getPseudoWeather("gravity"))):
		applies = false
	if ((pokemon.removeVolatile("fly")) or (pokemon.removeVolatile("bounce"))):
		applies = true
		battle.queue.cancelMove(pokemon)
		pokemon.removeVolatile("twoturnmove")
	if JS.truthy(JS.getp(pokemon.volatiles, "magnetrise")):
		applies = true
		JS.del(pokemon.volatiles, "magnetrise")
	if JS.truthy(JS.getp(pokemon.volatiles, "telekinesis")):
		applies = true
		JS.del(pokemon.volatiles, "telekinesis")
	if not (applies):
		return false
	battle.add("-start", pokemon, "Smack Down")
	return null

func condition__on_restart(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((pokemon.removeVolatile("fly")) or (pokemon.removeVolatile("bounce"))):
		battle.queue.cancelMove(pokemon)
		pokemon.removeVolatile("twoturnmove")
		battle.add("-start", pokemon, "Smack Down")
	return null
