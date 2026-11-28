extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(battle.effectState, "target"), "activeTurns")):
		return null
	if ((((((JS.seq(target, source)) or (JS.getp(move, "hasBounced")))) or (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "reflectable")))))) or (JS.truthy(target.isSemiInvulnerable()))):
		return null
	var newMove: Variant = battle.dex.getActiveMove(JS.getp(move, "id"))
	JS.setp(newMove, "hasBounced", true)
	JS.setp(newMove, "pranksterBoosted", false)
	battle.actions.useMove(newMove, target, {"target": source})
	return JS.NULL

func on_ally_try_hit_side(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(battle.effectState, "target"), "activeTurns")):
		return null
	if ((((((target.isAlly(source)) or (JS.getp(move, "hasBounced")))) or (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "reflectable")))))) or (JS.truthy(target.isSemiInvulnerable()))):
		return null
	var newMove: Variant = battle.dex.getActiveMove(JS.getp(move, "id"))
	JS.setp(newMove, "hasBounced", true)
	JS.setp(newMove, "pranksterBoosted", false)
	battle.actions.useMove(newMove, JS.getp(battle.effectState, "target"), {"target": source})
	JS.setp(move, "hasBounced", true)
	return JS.NULL
