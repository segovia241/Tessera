extends BattleAbility

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "frz"):
		battle.add("-activate", pokemon, "ability: Magma Armor")
		pokemon.cureStatus()
	return null

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (type == "frz"):
		return false
	return null
