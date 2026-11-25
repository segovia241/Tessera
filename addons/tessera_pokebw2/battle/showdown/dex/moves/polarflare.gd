extends BattleMove

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((JS.getp(pokemon.baseSpecies, "baseSpecies") == "Ramnarok")) and (not (pokemon.transformed))):
		var forme: Variant = ("" if JS.seq(JS.getp(pokemon.species, "id"), "ramnarokradiant") else "-Radiant")
		pokemon.formeChange(("Ramnarok" + forme), battle.effect, false, "0", "[msg]")
	return null
