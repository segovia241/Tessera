extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_emergency_exit(battle: Variant, originalHp: Variant = null, target: Variant = null) -> Variant:
	if ((((not (JS.truthy(target.hp))) or ((JS.to_num(target.hp) > JS.div(target.maxhp, 2))))) or ((originalHp <= JS.div(target.maxhp, 2)))):
		return null
	if ((((not (JS.truthy(battle.canSwitch(target.side)))) or (target.forceSwitchFlag))) or (JS.truthy(target.switchFlag))):
		return null
	var _it1: Variant = battle.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = side.active
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var active: Variant = _it3[_i4]
			_i4 += 1
			active.switchFlag = false
	target.switchFlag = true
	battle.add("-activate", target, "ability: Emergency Exit")
	return null
