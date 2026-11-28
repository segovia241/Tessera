extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_prepare_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (not (JS.getp(move, "type") == "Grass")):
		battle.attrLastMove(("[anim] Ivy Cudgel " + JS.getp(move, "type")))
	return null

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var _sw1: Variant = JS.getp(pokemon.species, "name")
	if JS.seq(_sw1, "Ogerpon-Wellspring") or JS.seq(_sw1, "Ogerpon-Wellspring-Tera"):
		JS.setp(move, "type", "Water")
	elif JS.seq(_sw1, "Ogerpon-Hearthflame") or JS.seq(_sw1, "Ogerpon-Hearthflame-Tera"):
		JS.setp(move, "type", "Fire")
	elif JS.seq(_sw1, "Ogerpon-Cornerstone") or JS.seq(_sw1, "Ogerpon-Cornerstone-Tera"):
		JS.setp(move, "type", "Rock")
	return null
