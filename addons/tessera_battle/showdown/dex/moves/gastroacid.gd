extends BattleMove

func on_try_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress")):
		return false
	if target.hasItem("Ability Shield"):
		battle.add("-block", target, "item: Ability Shield")
		return JS.NULL
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if pokemon.hasItem("Ability Shield"):
		return false
	battle.add("-endability", pokemon)
	battle.singleEvent("End", pokemon.getAbility(), pokemon.abilityState, pokemon, pokemon, "gastroacid")
	return null

func condition__on_copy(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(pokemon.getAbility(), "flags"), "cantsuppress")):
		pokemon.removeVolatile("gastroacid")
	return null
