extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((((((((source) and ((not JS.seq(source, target))))) and (JS.truthy(target.hp)))) and (JS.truthy(move)))) and ((not (JS.getp(move, "category") == "Status"))))) and (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "futuremove"))))):
		if ((((((not (JS.truthy(battle.canSwitch(target.side)))) or (target.forceSwitchFlag))) or (target.beingCalledBack))) or (target.isSkyDropped())):
			return null
		if ((JS.truthy(JS.getp(target.volatiles, "commanding"))) or (JS.truthy(JS.getp(target.volatiles, "commanded")))):
			return null
		var _it1: Variant = battle.getAllActive()
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var pokemon: Variant = _it1[_i2]
			_i2 += 1
			if JS.seq(pokemon.switchFlag, true):
				return null
		target.switchFlag = true
		if target.useItem():
			source.switchFlag = false
		else:
			target.switchFlag = false
	return null
