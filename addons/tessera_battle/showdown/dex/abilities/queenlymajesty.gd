extends BattleAbility

func on_foe_try_move(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var targetAllExceptions: Variant = ["perishsong", "flowershield", "rototiller"]
	if (((JS.getp(move, "target") == "foeSide")) or ((((JS.getp(move, "target") == "all")) and (not (JS.includes(targetAllExceptions, JS.getp(move, "id"))))))):
		return null
	var dazzlingHolder: Variant = JS.getp(battle.effectState, "target")
	if ((((source.isAlly(dazzlingHolder)) or ((JS.getp(move, "target") == "all")))) and ((JS.to_num(JS.getp(move, "priority")) > 0.1))):
		battle.attrLastMove("[still]")
		battle.add("cant", dazzlingHolder, "ability: Queenly Majesty", move, ("[of] " + JS.string(target)))
		return false
	return null
