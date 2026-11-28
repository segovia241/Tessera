extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_prepare_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var _t1: Variant = (not not (JS.truthy(battle.queue.willAct())))
	return (battle.runEvent("StallMove", pokemon) if (_t1) else _t1)

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("stall")
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-singleturn", target, "move: Endure")
	return null

func condition__on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move")) and ((damage >= JS.to_num(target.hp)))):
		battle.add("-activate", target, "move: Endure")
		return (target.hp - 1)
	return null
