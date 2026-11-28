extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Electric")) and ((JS.to_num(JS.getp(target.getMoveHitData(move), "typeMod")) > 0))):
		var hitSub: Variant = ((((JS.truthy(JS.getp(target.volatiles, "substitute"))) and (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "bypasssub")))))) and (not (((JS.getp(move, "infiltrates")) and ((JS.to_num(battle.gen) >= 6))))))
		if hitSub:
			return null
		if target.eatItem():
			battle.debug("-50% reduction")
			battle.add("-enditem", target, battle.effect, "[weaken]")
			return battle.chainModify(0.5)
	return null

func on_eat(battle: Variant) -> Variant:
	pass
	return null
