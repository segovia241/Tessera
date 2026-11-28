extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var _f1: Variant = func(p: Variant = null) -> Variant:
		return ((((JS.seq(JS.getp(p, "source"), target)) and ((JS.to_num(JS.getp(p, "damage")) > 0)))) and (JS.getp(p, "thisTurn")))
	var damagedByTarget: Variant = JS.some(pokemon.attackedBy, _f1)
	if damagedByTarget:
		battle.debug(("BP doubled for getting hit by " + JS.string(target)))
		return (JS.getp(move, "basePower") * 2)
	return JS.getp(move, "basePower")
