extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_base_power(battle: Variant, relayVar: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var bp: Variant = JS.max_(1, JS.getp(move, "basePower"))
	bp = bp * JS.num(pow(2, JS.getp(JS.getp(source.volatiles, "rolloutstorage"), "contactHitCount")))
	if JS.truthy(JS.getp(source.volatiles, "defensecurl")):
		bp = bp * 2
	source.removeVolatile("rolloutstorage")
	return bp
