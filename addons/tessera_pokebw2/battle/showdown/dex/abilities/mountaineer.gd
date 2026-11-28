extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "stealthrock"):
		return false
	return null

func on_try_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((JS.getp(move, "type") == "Rock")) and (not (JS.truthy(target.activeTurns)))):
		battle.add("-immune", target, "[from] ability: Mountaineer")
		return JS.NULL
	return null
