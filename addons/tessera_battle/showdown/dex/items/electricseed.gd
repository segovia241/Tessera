extends BattleItem

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (pokemon.ignoringItem())) and (battle.field.isTerrain("electricterrain"))):
		pokemon.useItem()
	return null

func on_terrain_change(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.field.isTerrain("electricterrain"):
		pokemon.useItem()
	return null
