extends BattleMove

func on_prepare_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (source.isAlly(target)):
		battle.attrLastMove(("[anim] Shell Side Arm " + JS.getp(move, "category")))
	return null

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if not (target):
		return null
	var atk: Variant = pokemon.getStat("atk", false, true)
	var spa: Variant = pokemon.getStat("spa", false, true)
	var def: Variant = target.getStat("def", false, true)
	var spd: Variant = target.getStat("spd", false, true)
	var physical: Variant = JS.floor_(JS.div(JS.floor_(JS.div(JS.floor_(((JS.floor_((JS.div((2 * pokemon.level), 5) + 2)) * 90) * atk)), def)), 50))
	var special: Variant = JS.floor_(JS.div(JS.floor_(JS.div(JS.floor_(((JS.floor_((JS.div((2 * pokemon.level), 5) + 2)) * 90) * spa)), spd)), 50))
	if (((physical > special)) or (((JS.seq(physical, special)) and (battle.randomChance(1, 2))))):
		JS.setp(move, "category", "Physical")
		JS.setp(JS.getp(move, "flags"), "contact", 1)
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (source.isAlly(target)):
		battle.hint((JS.getp(move, "category") + " Shell Side Arm"))
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (source.isAlly(target)):
		battle.hint((JS.getp(move, "category") + " Shell Side Arm"))
	return null
