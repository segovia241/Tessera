extends BattleMove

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
	if ((not (target.fainted)) and ((((JS.to_num(target.hp) < JS.to_num(target.maxhp))) or (JS.truthy(target.status))))):
		target.heal(target.maxhp)
		target.clearStatus()
		battle.add("-heal", target, target.getHealth, "[from] move: Healing Wish")
		target.side.removeSlotCondition(target, "healingwish")
	return null
