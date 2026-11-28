extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var setSpecies: Variant = battle.dex.species.get_(JS.getp(JS.getp(move, "allies").pop_front().set_, "species"))
	var bp: Variant = (5 + JS.floor_(JS.div(JS.getp(JS.getp(setSpecies, "baseStats"), "atk"), 10)))
	battle.debug(("BP for " + JS.getp(setSpecies, "name") + " hit: " + JS.string(bp)))
	return bp

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	var _f1: Variant = func(ally: Variant = null) -> Variant:
		return ((JS.seq(ally, pokemon)) or (((not (ally.fainted)) and (not (JS.truthy(ally.status))))))
	JS.setp(move, "allies", JS.filter(pokemon.side.pokemon, _f1))
	JS.setp(move, "multihit", JS.getp(move, "allies").size())
	return null
