extends BattleAbility

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(battle.effectState, "unnerved")):
		return null
	battle.add("-ability", pokemon, "Unnerve")
	JS.setp(battle.effectState, "unnerved", true)
	return null

func on_end(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "unnerved", false)
	return null

func on_foe_try_eat_item(battle: Variant) -> Variant:
	return (not JS.truthy(JS.getp(battle.effectState, "unnerved")))
