extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasItem("lightclay")):
		return 8
	return 5

func condition__on_any_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (((((not JS.seq(target, source))) and (JS.truthy(JS.call_method(JS.getp(battle.effectState, "target"), "hasAlly", [target]))))) and ((battle.getCategory(move) == "Special"))):
		if ((not (JS.getp(target.getMoveHitData(move), "crit"))) and (not (JS.getp(move, "infiltrates")))):
			battle.debug("Light Screen weaken")
			if (JS.to_num(battle.activePerHalf) > 1):
				return battle.chainModify([2732, 4096])
			return battle.chainModify(0.5)
	return null

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "move: Light Screen")
	return null

func condition__on_side_end(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sideend", side, "move: Light Screen")
	return null
