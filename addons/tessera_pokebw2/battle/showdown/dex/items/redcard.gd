extends BattleItem

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((((((((source) and ((not JS.seq(source, target))))) and (JS.truthy(source.hp)))) and (JS.truthy(target.hp)))) and (JS.truthy(move)))) and ((not (JS.getp(move, "category") == "Status")))):
		if ((((((not (source.isActive)) or (not (JS.truthy(battle.canSwitch(source.side)))))) or (source.forceSwitchFlag))) or (target.forceSwitchFlag)):
			return null
		if target.useItem(source):
			if JS.truthy(battle.runEvent("DragOut", source, target, move)):
				source.forceSwitchFlag = true
	return null
