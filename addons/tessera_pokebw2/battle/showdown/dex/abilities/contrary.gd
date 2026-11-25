extends BattleAbility

func on_change_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "zpower"):
		return null
	var i: Variant = null
	for _k1: Variant in JS.keys(boost):
		i = _k1
		JS.setp(boost, i, JS.to_num(JS.getp(boost, i)) * -1)
	return null
