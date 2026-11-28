extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (JS.truthy(target.hp)):
		return null
	if ((((null if JS.nullish(move) else JS.getp(move, "effectType")) == "Move")) and (JS.getp(target.getMoveHitData(move), "crit"))):
		battle.boost({"atk": 12}, target, target)
	return null
