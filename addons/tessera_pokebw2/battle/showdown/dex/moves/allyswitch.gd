extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_prepare_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	return pokemon.addVolatile("allyswitch")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var success: Variant = true
	if (((not (battle.gameType == "doubles"))) and ((not (battle.gameType == "triples")))):
		success = false
	if ((JS.seq(pokemon.side.active.size(), 3)) and (JS.seq(pokemon.position, 1))):
		success = false
	var newPosition: Variant = (((pokemon.side.active.size() - 1) if JS.seq(pokemon.position, 0) else 0))
	if not (JS.getp(pokemon.side.active, newPosition)):
		success = false
	if JS.getp(pokemon.side.active, newPosition).fainted:
		success = false
	if not (success):
		battle.add("-fail", pokemon, "move: Ally Switch")
		battle.attrLastMove("[still]")
		return battle.NOT_FAIL
	battle.swapPosition(pokemon, newPosition, "[from] move: Ally Switch")
	return null

func condition__on_start(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "counter", 3)
	return null

func condition__on_restart(battle: Variant, pokemon: Variant = null) -> Variant:
	var counter: Variant = (JS.getp(battle.effectState, "counter") if JS.truthy(JS.getp(battle.effectState, "counter")) else 1)
	battle.debug(("Ally Switch success chance: " + JS.string(JS.round_(JS.div(100, counter))) + "%"))
	var success: Variant = battle.randomChance(1, counter)
	if not (success):
		JS.del(pokemon.volatiles, "allyswitch")
		return false
	if (JS.to_num(JS.getp(battle.effectState, "counter")) < JS.to_num(JS.getp((battle.effect), "counterMax"))):
		JS.setp(battle.effectState, "counter", JS.to_num(JS.getp(battle.effectState, "counter")) * 3)
	JS.setp(battle.effectState, "duration", 2)
	return null
