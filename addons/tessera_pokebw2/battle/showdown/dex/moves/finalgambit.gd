extends BattleMove

func damage_callback(battle: Variant, pokemon: Variant = null) -> Variant:
	var damage: Variant = pokemon.hp
	pokemon.faint()
	return damage
