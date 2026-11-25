extends BattleItem

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (((((type == "sandstorm")) or ((type == "hail")))) or ((type == "powder"))):
		return false
	return null

func on_try_hit(battle: Variant, pokemon: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(JS.getp(move, "flags"), "powder"))) and ((not JS.seq(pokemon, source))))) and (battle.dex.getImmunity("powder", pokemon))):
		battle.add("-activate", pokemon, "item: Safety Goggles", JS.getp(move, "name"))
		return JS.NULL
	return null
