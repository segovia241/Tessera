extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	JS.setp(battle.effectState, "hp", JS.div(source.maxhp, 2))
	JS.setp(battle.effectState, "startingTurn", battle.getOverflowedTurnCount())
	if (((JS.to_num(battle.gen) >= 8)) and (JS.seq(JS.getp(battle.effectState, "startingTurn"), 255))):
		battle.hint(("In Gen 8+, Wish will never resolve when used on the " + JS.string(battle.turn) + "th turn."))
	return null

func condition__on_restart(battle: Variant) -> Variant:
	if (((JS.to_num(battle.gen) >= 8)) and (JS.seq(JS.getp(battle.effectState, "startingTurn"), 255))):
		battle.hint("A previous Wish is stuck on this slot and will never resolve.")
	return false

func condition__on_residual(battle: Variant, target: Variant = null) -> Variant:
	if (battle.getOverflowedTurnCount() <= JS.to_num(JS.getp(battle.effectState, "startingTurn"))):
		return null
	target.side.removeSlotCondition(battle.getAtSlot(JS.getp(battle.effectState, "sourceSlot")), "wish")
	return null

func condition__on_end(battle: Variant, target: Variant = null) -> Variant:
	if ((target) and (not (target.fainted))):
		var damage: Variant = battle.heal(JS.getp(battle.effectState, "hp"), target, target)
		if JS.truthy(damage):
			battle.add("-heal", target, target.getHealth, "[from] move: Wish", ("[wisher] " + JS.string(JS.getp(JS.getp(battle.effectState, "source"), "name"))))
	return null
