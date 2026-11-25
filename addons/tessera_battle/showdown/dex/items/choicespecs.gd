extends BattleItem

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "choicelock")):
		battle.debug("removing choicelock")
	pokemon.removeVolatile("choicelock")
	return null

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	pokemon.addVolatile("choicelock")
	return null

func on_modify_sp_a(battle: Variant, spa: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "dynamax")):
		return null
	return battle.chainModify(1.5)
