extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit_field(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var sideConditions: Variant = ["mist", "lightscreen", "reflect", "spikes", "safeguard", "tailwind", "toxicspikes", "stealthrock", "waterpledge", "firepledge", "grasspledge", "stickyweb", "auroraveil", "luckychant", "gmaxsteelsurge", "gmaxcannonade", "gmaxvinelash", "gmaxwildfire", "gmaxvolcalith"]
	var success: Variant = false
	if (battle.gameType == "freeforall"):
		var sides: Variant = [JS.getp(battle.sides, 0), JS.getp(battle.sides, 3), JS.getp(battle.sides, 1), JS.getp(battle.sides, 2)]
		var temp: Variant = {"0": {}, "1": {}, "2": {}, "3": {}}
		var _it1: Variant = sides
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var side: Variant = _it1[_i2]
			_i2 += 1
			for _k3: Variant in JS.keys(side.sideConditions):
				var id: Variant = _k3
				if not (JS.includes(sideConditions, id)):
					continue
				JS.setp(JS.getp(temp, side.n), id, JS.getp(side.sideConditions, id))
				JS.del(side.sideConditions, id)
				success = true
		var i: Variant = 0
		while (i < 4):
			var sourceSideConditions: Variant = JS.getp(temp, JS.getp(sides, i).n)
			var targetSide: Variant = JS.getp(sides, JS.mod(((i + 1)), 4))
			for _k4: Variant in JS.keys(sourceSideConditions):
				var id_2: Variant = _k4
				JS.setp(targetSide.sideConditions, id_2, JS.getp(sourceSideConditions, id_2))
				JS.setp(JS.getp(targetSide.sideConditions, id_2), "target", targetSide)
			i = i + 1
	else:
		var sourceSideConditions_2: Variant = source.side.sideConditions
		var targetSideConditions: Variant = source.side.foe.sideConditions
		var sourceTemp: Variant = {}
		var targetTemp: Variant = {}
		for _k5: Variant in JS.keys(sourceSideConditions_2):
			var id_3: Variant = _k5
			if not (JS.includes(sideConditions, id_3)):
				continue
			JS.setp(sourceTemp, id_3, JS.getp(sourceSideConditions_2, id_3))
			JS.del(sourceSideConditions_2, id_3)
			success = true
		for _k6: Variant in JS.keys(targetSideConditions):
			var id_4: Variant = _k6
			if not (JS.includes(sideConditions, id_4)):
				continue
			JS.setp(targetTemp, id_4, JS.getp(targetSideConditions, id_4))
			JS.del(targetSideConditions, id_4)
			success = true
		for _k7: Variant in JS.keys(sourceTemp):
			var id_5: Variant = _k7
			JS.setp(targetSideConditions, id_5, JS.getp(sourceTemp, id_5))
			JS.setp(JS.getp(targetSideConditions, id_5), "target", source.side.foe)
		for _k8: Variant in JS.keys(targetTemp):
			var id_6: Variant = _k8
			JS.setp(sourceSideConditions_2, id_6, JS.getp(targetTemp, id_6))
			JS.setp(JS.getp(sourceSideConditions_2, id_6), "target", source.side)
	if not (success):
		return false
	battle.add("-swapsideconditions")
	battle.add("-activate", source, "move: Court Change")
	return null
