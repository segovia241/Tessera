extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_immunity(battle: Variant, type: Variant = null, pokemon: Variant = null) -> Variant:
	if (((((type == "sandstorm")) or ((type == "hail")))) or ((type == "powder"))):
		return false
	return null

func on_try_hit(battle: Variant, pokemon: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.truthy(JS.getp(JS.getp(move, "flags"), "powder"))) and ((not JS.seq(pokemon, source))))) and (battle.dex.getImmunity("powder", pokemon))):
		battle.add("-activate", pokemon, "item: Safety Goggles", JS.getp(move, "name"))
		return JS.NULL
	return null
