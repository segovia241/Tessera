extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((not (JS.truthy(JS.getp(pokemon.volatiles, "furycutter")))) or (JS.seq(JS.getp(move, "hit"), 1))):
		pokemon.addVolatile("furycutter")
	var bp: Variant = JS.call_fn(battle.clampIntRange, battle, [(JS.getp(move, "basePower") * JS.to_num(JS.getp(JS.getp(pokemon.volatiles, "furycutter"), "multiplier"))), 1, 160])
	battle.debug(("BP: " + JS.string(bp)))
	return bp

func condition__on_start(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "multiplier", 1)
	return null

func condition__on_restart(battle: Variant) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "multiplier")) < 4):
		JS.setp(battle.effectState, "multiplier", JS.lshift(JS.getp(battle.effectState, "multiplier"), 1))
	JS.setp(battle.effectState, "duration", 2)
	return null
