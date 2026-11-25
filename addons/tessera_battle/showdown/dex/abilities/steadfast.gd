extends BattleAbility

func on_flinch(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.boost({"spe": 1})
	return null
