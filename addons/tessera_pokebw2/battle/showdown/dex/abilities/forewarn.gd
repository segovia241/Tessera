extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	var warnMoves: Variant = []
	var warnBp: Variant = 1
	var _it1: Variant = pokemon.foes()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var target: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = target.moveSlots
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var moveSlot: Variant = _it3[_i4]
			_i4 += 1
			var move: Variant = battle.dex.moves.get_(JS.getp(moveSlot, "move"))
			var bp: Variant = JS.getp(move, "basePower")
			if JS.getp(move, "ohko"):
				bp = 150
			if ((((JS.seq(JS.getp(move, "id"), "counter")) or (JS.seq(JS.getp(move, "id"), "metalburst")))) or (JS.seq(JS.getp(move, "id"), "mirrorcoat"))):
				bp = 120
			if JS.seq(bp, 1):
				bp = 80
			if ((not (JS.truthy(bp))) and ((not (JS.getp(move, "category") == "Status")))):
				bp = 80
			if (bp > warnBp):
				warnMoves = [[move, target]]
				warnBp = bp
			elif JS.seq(bp, warnBp):
				warnMoves.append([move, target])
	if not (JS.truthy(warnMoves.size())):
		return null
	var _t5: Variant = battle.sample(warnMoves)
	var warnMoveName: Variant = JS.getp(_t5, 0)
	var warnTarget: Variant = JS.getp(_t5, 1)
	battle.add("-activate", pokemon, "ability: Forewarn", warnMoveName, ("[of] " + JS.string(warnTarget)))
	return null
