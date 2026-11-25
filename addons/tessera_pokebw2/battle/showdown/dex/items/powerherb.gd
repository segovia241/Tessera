extends BattleItem

func on_charge_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if pokemon.useItem():
		battle.debug(("power herb - remove charge turn for " + JS.string(JS.getp(move, "id"))))
		battle.attrLastMove("[still]")
		battle.addMove("-anim", pokemon, JS.getp(move, "name"), target)
		return false
	return null
