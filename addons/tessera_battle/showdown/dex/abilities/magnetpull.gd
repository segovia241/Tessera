extends BattleAbility

func on_foe_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((pokemon.hasType("Steel")) and (pokemon.isAdjacent(JS.getp(battle.effectState, "target")))):
		pokemon.tryTrap(true)
	return null

func on_foe_maybe_trap_pokemon(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	if not (source):
		source = JS.getp(battle.effectState, "target")
	if ((not (source)) or (not (pokemon.isAdjacent(source)))):
		return null
	if ((not (pokemon.knownType)) or (pokemon.hasType("Steel"))):
		pokemon.maybeTrapped = true
	return null
