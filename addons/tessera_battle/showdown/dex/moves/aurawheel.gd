extends BattleMove

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if (JS.getp(source.species, "baseSpecies") == "Morpeko"):
		return null
	battle.attrLastMove("[still]")
	battle.add("-fail", source, "move: Aura Wheel")
	battle.hint("Only a Pokemon whose form is Morpeko or Morpeko-Hangry can use this move.")
	return JS.NULL

func on_modify_type(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if (JS.getp(pokemon.species, "name") == "Morpeko-Hangry"):
		JS.setp(move, "type", "Dark")
	else:
		JS.setp(move, "type", "Electric")
	return null
