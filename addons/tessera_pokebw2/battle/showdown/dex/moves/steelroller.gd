extends BattleMove

func on_try(battle: Variant) -> Variant:
	return (not battle.field.isTerrain(""))

func on_hit(battle: Variant) -> Variant:
	battle.field.clearTerrain()
	return null

func on_after_sub_damage(battle: Variant) -> Variant:
	battle.field.clearTerrain()
	return null
