extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(pokemon.abilityState, "gluttony", true)
	return null

func on_damage(battle: Variant, item: Variant = null, pokemon: Variant = null) -> Variant:
	JS.setp(pokemon.abilityState, "gluttony", true)
	return null
