extends BattleItem

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((((pokemon.isActive) and ((JS.getp(pokemon.baseSpecies, "name") == "Kyogre")))) and (not (pokemon.transformed))):
		pokemon.formeChange("Kyogre-Primal", battle.effect, true)
	return null

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	if (JS.getp(source.baseSpecies, "baseSpecies") == "Kyogre"):
		return false
	return true
