extends BattleItem

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((((pokemon.isActive) and ((JS.getp(pokemon.baseSpecies, "name") == "Groudon")))) and (not (pokemon.transformed))):
		pokemon.formeChange("Groudon-Primal", battle.effect, true)
	return null

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	if (JS.getp(source.baseSpecies, "baseSpecies") == "Groudon"):
		return false
	return true
