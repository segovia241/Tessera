extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((JS.getp(pokemon.baseSpecies, "baseSpecies") == "Ramnarok")) and (not (pokemon.transformed))):
		var forme: Variant = ("" if JS.seq(JS.getp(pokemon.species, "id"), "ramnarokradiant") else "-Radiant")
		pokemon.formeChange(("Ramnarok" + forme), battle.effect, false, "0", "[msg]")
	return null
