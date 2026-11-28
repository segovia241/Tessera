extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((not (JS.truthy(JS.getp(move, "damage")))) and (not (JS.truthy(JS.getp(move, "damageCallback")))))) and ((JS.to_num(JS.getp(target.getMoveHitData(move), "typeMod")) > 0))):
		target.useItem()
	return null
