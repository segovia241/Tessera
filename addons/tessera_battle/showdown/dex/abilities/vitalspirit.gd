extends BattleAbility

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "slp"):
		battle.add("-activate", pokemon, "ability: Vital Spirit")
		pokemon.cureStatus()
	return null

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(status, "id"), "slp")):
		return null
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		battle.add("-immune", target, "[from] ability: Vital Spirit")
	return false

func on_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "yawn"):
		battle.add("-immune", target, "[from] ability: Vital Spirit")
		return JS.NULL
	return null
