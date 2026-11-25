extends BattleMove

func on_after_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	battle.field.clearTerrain()
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null) -> Variant:
	if JS.truthy(source.hp):
		battle.field.clearTerrain()
	return null
