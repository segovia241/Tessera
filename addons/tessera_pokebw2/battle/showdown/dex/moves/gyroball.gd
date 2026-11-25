extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null) -> Variant:
	var power: Variant = (JS.floor_(JS.div((25 * target.getStat("spe")), pokemon.getStat("spe"))) + 1)
	if not ((not is_inf(float(JS.to_num(power))) and not JS.is_nan_(power))):
		power = 1
	if (power > 150):
		power = 150
	battle.debug(("BP: " + JS.string(power)))
	return power
