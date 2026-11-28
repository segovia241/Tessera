extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_side_start(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sidestart", side, "move: Sticky Web")
	return null

func condition__on_switch_in(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (pokemon.isGrounded())) or (pokemon.hasItem("heavydutyboots"))):
		return null
	battle.add("-activate", pokemon, "move: Sticky Web")
	battle.boost({"spe": -1}, pokemon, JS.getp(pokemon.side.foe.active, 0), battle.dex.getActiveMove("stickyweb"))
	return null
