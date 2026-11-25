extends BattleAbility

func on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-ability", pokemon, "Cloud Nine")
	JS.call_fn((JS.getp((battle.effect), "onStart")), battle, [pokemon])
	return null

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(pokemon.abilityState, "ending", false)
	battle.eachEvent("WeatherChange", battle.effect)
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(JS.getp(pokemon, "abilityState"), "ending", true)
	battle.eachEvent("WeatherChange", battle.effect)
	return null
