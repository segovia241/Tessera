extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_battle_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if (not JS.seq(pokemon.item, "rustedshield")):
		return null
	var rawSpecies: Variant = battle.dex.species.get_("Zamazenta-Crowned")
	var species: Variant = pokemon.setSpecies(rawSpecies)
	if not (JS.truthy(species)):
		return null
	pokemon.baseSpecies = rawSpecies
	pokemon.details = pokemon.getUpdatedDetails()
	pokemon.setAbility(JS.getp(JS.getp(species, "abilities"), "0"), JS.NULL, JS.NULL, true)
	pokemon.baseAbility = pokemon.ability
	var ironHeadIndex: Variant = JS.index_of(pokemon.baseMoves, "ironhead")
	if (ironHeadIndex >= 0):
		var move: Variant = battle.dex.moves.get_("behemothbash")
		var pp: Variant = battle.calculatePP(move, JS.getp(pokemon.ppUps, ironHeadIndex))
		JS.setp(pokemon.baseMoveSlots, ironHeadIndex, {"move": JS.getp(move, "name"), "id": JS.getp(move, "id"), "pp": pp, "maxpp": pp, "target": JS.getp(move, "target"), "disabled": false, "disabledSource": "", "used": false})
		pokemon.moveSlots = JS.arr_slice(pokemon.baseMoveSlots)
	return null
