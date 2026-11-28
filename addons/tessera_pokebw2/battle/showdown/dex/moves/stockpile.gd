extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(source.volatiles, "stockpile"))) and ((JS.to_num(JS.getp(JS.getp(source.volatiles, "stockpile"), "layers")) >= 3))):
		return false
	return null

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	JS.setp(battle.effectState, "layers", 1)
	JS.setp(battle.effectState, "def", 0)
	JS.setp(battle.effectState, "spd", 0)
	battle.add("-start", target, ("stockpile" + JS.string(JS.getp(battle.effectState, "layers"))))
	var _t1: Variant = [JS.getp(target.boosts, "def"), JS.getp(target.boosts, "spd")]
	var curDef: Variant = JS.getp(_t1, 0)
	var curSpD: Variant = JS.getp(_t1, 1)
	battle.boost({"def": 1, "spd": 1}, target, target)
	if (not JS.seq(curDef, JS.getp(target.boosts, "def"))):
		JS.setp(battle.effectState, "def", JS.to_num(JS.getp(battle.effectState, "def")) - 1)
	if (not JS.seq(curSpD, JS.getp(target.boosts, "spd"))):
		JS.setp(battle.effectState, "spd", JS.to_num(JS.getp(battle.effectState, "spd")) - 1)
	return null

func condition__on_restart(battle: Variant, target: Variant = null) -> Variant:
	if (JS.to_num(JS.getp(battle.effectState, "layers")) >= 3):
		return false
	JS.setp(battle.effectState, "layers", JS.to_num(JS.getp(battle.effectState, "layers")) + 1)
	battle.add("-start", target, ("stockpile" + JS.string(JS.getp(battle.effectState, "layers"))))
	var curDef: Variant = JS.getp(target.boosts, "def")
	var curSpD: Variant = JS.getp(target.boosts, "spd")
	battle.boost({"def": 1, "spd": 1}, target, target)
	if (not JS.seq(curDef, JS.getp(target.boosts, "def"))):
		JS.setp(battle.effectState, "def", JS.to_num(JS.getp(battle.effectState, "def")) - 1)
	if (not JS.seq(curSpD, JS.getp(target.boosts, "spd"))):
		JS.setp(battle.effectState, "spd", JS.to_num(JS.getp(battle.effectState, "spd")) - 1)
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(battle.effectState, "def"))) or (JS.truthy(JS.getp(battle.effectState, "spd")))):
		var boosts: Variant = {}
		if JS.truthy(JS.getp(battle.effectState, "def")):
			JS.setp(boosts, "def", JS.getp(battle.effectState, "def"))
		if JS.truthy(JS.getp(battle.effectState, "spd")):
			JS.setp(boosts, "spd", JS.getp(battle.effectState, "spd"))
		battle.boost(boosts, target, target)
	battle.add("-end", target, "Stockpile")
	if (((not JS.seq(JS.getp(battle.effectState, "def"), (JS.to_num(JS.getp(battle.effectState, "layers")) * -1)))) or ((not JS.seq(JS.getp(battle.effectState, "spd"), (JS.to_num(JS.getp(battle.effectState, "layers")) * -1))))):
		battle.hint("In Gen 7, Stockpile keeps track of how many times it successfully altered each stat individually.")
	return null
