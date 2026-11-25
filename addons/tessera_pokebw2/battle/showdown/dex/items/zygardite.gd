extends BattleItem

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	return (not (JS.getp(source.baseSpecies, "baseSpecies") == "Zygarde"))
