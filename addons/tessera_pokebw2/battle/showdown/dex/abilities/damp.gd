extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_any_try_move(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if JS.includes(["explosion", "mindblown", "mistyexplosion", "selfdestruct"], JS.getp(effect, "id")):
		battle.attrLastMove("[still]")
		battle.add("cant", JS.getp(battle.effectState, "target"), "ability: Damp", effect, ("[of] " + JS.string(target)))
		return false
	return null

func on_any_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "name")) == "Aftermath"):
		return false
	return null
