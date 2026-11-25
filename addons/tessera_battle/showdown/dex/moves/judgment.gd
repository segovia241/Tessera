extends BattleMove

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if pokemon.ignoringItem():
		return null
	var item: Variant = pokemon.getItem()
	if ((((JS.truthy(JS.getp(item, "id"))) and (JS.getp(item, "onPlate")))) and (not (JS.getp(item, "zMove")))):
		JS.setp(move, "type", JS.getp(item, "onPlate"))
	return null
