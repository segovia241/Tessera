extends BattleMove

func damage_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	return (target.getUndynamaxedHP() - pokemon.hp)

func on_try_immunity(battle: Variant, target: Variant = null, pokemon: Variant = null) -> Variant:
	return (JS.to_num(pokemon.hp) < JS.to_num(target.hp))
