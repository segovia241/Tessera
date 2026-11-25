extends BattleItem

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	return (not (null if JS.nullish(JS.getp(item, "megaStone")) else JS.getp(JS.getp(item, "megaStone"), JS.getp(source.baseSpecies, "baseSpecies"))))
