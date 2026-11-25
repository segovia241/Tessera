extends BattleCondition

func on_base_power(battle: Variant, basePower: Variant = null, user: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	battle.debug("Gem Boost")
	return battle.chainModify([5325, 4096])
