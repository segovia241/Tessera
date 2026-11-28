extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func damage_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	var hp75: Variant = JS.floor_(JS.div((target.getUndynamaxedHP() * 3), 4))
	if ((((((((JS.truthy(JS.getp(target.volatiles, "protect"))) or (JS.truthy(JS.getp(target.volatiles, "banefulbunker"))))) or (JS.truthy(JS.getp(target.volatiles, "kingsshield"))))) or (JS.truthy(JS.getp(target.volatiles, "spikyshield"))))) or (JS.truthy(target.side.getSideCondition("matblock")))):
		battle.add("-zbroken", target)
		return JS.call_fn(battle.clampIntRange, battle, [JS.ceil_((JS.div(hp75, 4) - 0.5)), 1])
	return JS.call_fn(battle.clampIntRange, battle, [hp75, 1])
