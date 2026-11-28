extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "counter", 3)
	return null

func on_stall_move(battle: Variant, pokemon: Variant = null) -> Variant:
	var counter: Variant = (JS.getp(battle.effectState, "counter") if JS.truthy(JS.getp(battle.effectState, "counter")) else 1)
	battle.debug(("Success chance: " + JS.string(JS.round_(JS.div(100, counter))) + "%"))
	var success: Variant = battle.randomChance(1, counter)
	if not (success):
		JS.del(pokemon.volatiles, "stall")
	return success

func on_restart(battle: Variant) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "counter")) < JS.to_num(JS.getp((battle.effect), "counterMax"))):
		JS.setp(battle.effectState, "counter", JS.to_num(JS.getp(battle.effectState, "counter")) * 3)
	JS.setp(battle.effectState, "duration", 2)
	return null
