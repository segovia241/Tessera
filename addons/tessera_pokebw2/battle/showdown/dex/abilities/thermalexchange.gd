extends BattleAbility

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "type") == "Fire"):
		battle.boost({"atk": 1})
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.seq(pokemon.status, "brn"):
		battle.add("-activate", pokemon, "ability: Thermal Exchange")
		pokemon.cureStatus()
	return null

func on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (not JS.seq(JS.getp(status, "id"), "brn")):
		return null
	if (null if JS.nullish((effect)) else JS.getp((effect), "status")):
		battle.add("-immune", target, "[from] ability: Thermal Exchange")
	return false
