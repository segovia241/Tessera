extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var _f2: Variant = func(move: Variant = null) -> Variant:
		var _t1: Variant = (((not (JS.getp(move, "isNonstandard"))) or ((JS.getp(move, "isNonstandard") == "Unobtainable"))))
		return ((JS.getp(JS.getp(move, "flags"), "metronome") if (_t1) else _t1))
	var moves: Variant = JS.filter(battle.dex.moves.all(), _f2)
	var randomMove: Variant = ""
	if JS.truthy(moves.size()):
		var _f3: Variant = func(a: Variant = null, b: Variant = null) -> Variant:
			return (JS.getp(a, "num") - JS.getp(b, "num"))
		JS.sort(moves, _f3)
		randomMove = JS.getp(battle.sample(moves), "id")
	if not (randomMove):
		return false
	battle.actions.useMove(randomMove, pokemon)
	return null
