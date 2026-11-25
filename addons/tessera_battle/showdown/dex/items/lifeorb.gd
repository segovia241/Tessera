extends BattleItem

func on_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	return battle.chainModify([5324, 4096])

func on_after_move_secondary_self(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((((((source) and ((not JS.seq(source, target))))) and (JS.truthy(move)))) and ((not (JS.getp(move, "category") == "Status"))))) and (not (source.forceSwitchFlag))):
		battle.damage(JS.div(source.baseMaxhp, 10), source, source, battle.dex.items.get_("lifeorb"))
	return null
