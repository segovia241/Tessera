extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.seq(pokemon.terastallized, "Stellar"):
		return 100
	return JS.getp(move, "basePower")

func on_prepare_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if source.terastallized:
		battle.attrLastMove(("[anim] Tera Blast " + source.teraType))
	return null

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if pokemon.terastallized:
		JS.setp(move, "type", pokemon.teraType)
	return null

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if ((pokemon.terastallized) and ((pokemon.getStat("atk", false, true) > pokemon.getStat("spa", false, true)))):
		JS.setp(move, "category", "Physical")
	if JS.seq(pokemon.terastallized, "Stellar"):
		JS.setp(move, "self", {"boosts": {"atk": -1, "spa": -1}})
	return null
