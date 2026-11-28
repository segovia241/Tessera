extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_residual(battle: Variant, target: Variant = null) -> Variant:
	if JS.seq(target.status, "slp"):
		JS.del(target.volatiles, "lockedmove")
	JS.setp(battle.effectState, "trueDuration", JS.to_num(JS.getp(battle.effectState, "trueDuration")) - 1)
	return null

func on_start(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	JS.setp(battle.effectState, "trueDuration", battle.random(2, 4))
	JS.setp(battle.effectState, "move", JS.getp(effect, "id"))
	return null

func on_restart(battle: Variant) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "trueDuration")) >= 2):
		JS.setp(battle.effectState, "duration", 2)
	return null

func on_after_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(JS.getp(battle.effectState, "duration"), 1):
		pokemon.removeVolatile("lockedmove")
	return null

func on_end(battle: Variant, target: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "trueDuration")) > 1):
		return null
	target.addVolatile("confusion")
	return null

func on_lock_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "dynamax")):
		return null
	return JS.getp(battle.effectState, "move")
