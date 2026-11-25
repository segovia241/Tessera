extends BattleMove

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	return (typeMod + battle.dex.getEffectiveness("Flying", type))
