extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Pressure")
	return null

func on_deduct_pp(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if target.isAlly(source):
		return null
	return 1
