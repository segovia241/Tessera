extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.includes(["Dark", "Bug", "Ghost"], JS.getp(move, "type")):
		battle.boost({"spe": 1})
	return null

func on_after_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((null if JS.nullish(effect) else JS.getp(effect, "name")) == "Intimidate")) and (JS.truthy(JS.getp(boost, "atk")))):
		battle.boost({"spe": 1})
	return null
