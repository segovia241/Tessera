extends BattleAbility

func on_modify_priority(battle: Variant, priority: Variant = null, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((null if JS.nullish(move) else JS.getp(move, "type")) == "Flying")) and (JS.seq(pokemon.hp, pokemon.maxhp))):
		return (priority + 1)
	return null
