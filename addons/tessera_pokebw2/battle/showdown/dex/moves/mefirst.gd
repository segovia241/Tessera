extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	var action: Variant = battle.queue.willMove(target)
	if not (JS.truthy(action)):
		return false
	var move: Variant = battle.dex.getActiveMove(JS.getp(JS.getp(action, "move"), "id"))
	if ((((JS.getp(action, "zmove")) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax"))):
		return false
	if JS.truthy(JS.getp(target.volatiles, "mustrecharge")):
		return false
	if (((JS.getp(move, "category") == "Status")) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "failmefirst")))):
		return false
	pokemon.addVolatile("mefirst")
	battle.actions.useMove(move, pokemon, {"target": target})
	return JS.NULL

func condition__on_base_power(battle: Variant, basePower: Variant = null) -> Variant:
	return battle.chainModify(1.5)
