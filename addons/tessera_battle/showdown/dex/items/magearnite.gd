extends BattleItem

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	return ((not (JS.truthy(JS.getp(item, "megaStone")))) or (((not (JS.getp(JS.getp(item, "megaStone"), JS.getp(source.baseSpecies, "name")))) and (not (JS.includes(JS.values(JS.getp(item, "megaStone")), JS.getp(source.baseSpecies, "name")))))))
