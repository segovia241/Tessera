extends BattleMove

func base_power_callback(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	var hp: Variant = target.hp
	var maxHP: Variant = target.maxhp
	var _t1: Variant = JS.floor_(JS.div(JS.floor_(JS.div(((((120 * ((100 * JS.floor_(JS.div((hp * 4096), maxHP))))) + 2048) - 1)), 4096)), 100))
	var bp: Variant = (_t1 if JS.truthy(_t1) else 1)
	battle.debug(("BP for " + JS.string(hp) + "/" + JS.string(maxHP) + " HP: " + JS.string(bp)))
	return bp
