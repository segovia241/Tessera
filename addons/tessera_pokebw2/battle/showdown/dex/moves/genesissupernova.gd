extends BattleMove

func secondary__self__on_hit(battle: Variant) -> Variant:
	battle.field.setTerrain("psychicterrain")
	return null
