extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress")):
		return null
	if ((target.newlySwitched) or (JS.truthy(battle.queue.willMove(target)))):
		return null
	target.addVolatile("gastroacid")
	return null

func on_after_sub_damage(battle: Variant, damage: Variant = null, target: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(target.getAbility(), "flags"), "cantsuppress")):
		return null
	if ((target.newlySwitched) or (JS.truthy(battle.queue.willMove(target)))):
		return null
	target.addVolatile("gastroacid")
	return null
