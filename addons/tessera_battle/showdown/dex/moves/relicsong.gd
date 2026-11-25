extends BattleMove

func on_after_move_secondary_self(battle: Variant, pokemon: Variant = null) -> Variant:
	if (((JS.getp(pokemon.baseSpecies, "baseSpecies") == "Meloetta")) and (not (pokemon.transformed))):
		var meloettaForme: Variant = ("" if JS.seq(JS.getp(pokemon.species, "id"), "meloettapirouette") else "-Pirouette")
		pokemon.formeChange(("Meloetta" + meloettaForme), battle.effect, false, "0", "[msg]")
	return null
