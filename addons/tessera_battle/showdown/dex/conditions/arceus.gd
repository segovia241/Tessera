extends BattleCondition

func on_type(battle: Variant, types: Variant = null, pokemon: Variant = null) -> Variant:
	if ((pokemon.transformed) or ((((not JS.seq(pokemon.ability, "multitype"))) and ((JS.to_num(battle.gen) >= 8))))):
		return types
	var type: Variant = "Normal"
	if JS.seq(pokemon.ability, "multitype"):
		type = JS.getp(pokemon.getItem(), "onPlate")
		if not (type):
			type = "Normal"
	return [type]
