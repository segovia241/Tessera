extends BattleAbility

func on_start(battle: Variant, source: Variant = null) -> Variant:
	battle.field.setTerrain("electricterrain")
	return null
