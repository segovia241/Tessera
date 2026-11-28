extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, source: Variant = null) -> Variant:
	if not (JS.truthy(battle.canSwitch(source.side))):
		battle.attrLastMove("[still]")
		battle.add("-fail", source)
		return battle.NOT_FAIL
	return null

func condition__on_switch_in(battle: Variant, target: Variant = null) -> Variant:
	battle.singleEvent("Swap", battle.effect, battle.effectState, target)
	return null

func condition__on_swap(battle: Variant, target: Variant = null) -> Variant:
	var _f1: Variant = func(moveSlot: Variant = null) -> Variant:
		return (JS.to_num(JS.getp(moveSlot, "pp")) < JS.to_num(JS.getp(moveSlot, "maxpp")))
	if ((not (target.fainted)) and ((((((JS.to_num(target.hp) < JS.to_num(target.maxhp))) or (JS.truthy(target.status)))) or (JS.some(target.moveSlots, _f1))))):
		target.heal(target.maxhp)
		target.clearStatus()
		var _it2: Variant = target.moveSlots
		var _i3: Variant = 0
		while _i3 < _it2.size():
			var moveSlot_2: Variant = _it2[_i3]
			_i3 += 1
			JS.setp(moveSlot_2, "pp", JS.getp(moveSlot_2, "maxpp"))
		battle.add("-heal", target, target.getHealth, "[from] move: Lunar Dance")
		target.side.removeSlotCondition(target, "lunardance")
	return null
