extends BattleAbility

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	var target: Variant = JS.getp(pokemon.side.foe.active, ((pokemon.side.foe.active.size() - 1) - pokemon.position))
	if target:
		pokemon.transformInto(target, battle.dex.abilities.get_("imposter"))
	return null
