extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (pokemon.ignoringItem())) and (battle.field.isTerrain("electricterrain"))):
		pokemon.useItem()
	return null

func on_terrain_change(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.field.isTerrain("electricterrain"):
		pokemon.useItem()
	return null
