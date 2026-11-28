extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__on_start(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-start", target, "move: Leech Seed")
	return null

func condition__on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	var target: Variant = battle.getAtSlot(JS.getp(JS.getp(pokemon.volatiles, "leechseed"), "sourceSlot"))
	if ((((not (target)) or (target.fainted))) or ((JS.to_num(target.hp) <= 0))):
		battle.debug("Nothing to leech into")
		return null
	var damage: Variant = battle.damage(JS.div(pokemon.baseMaxhp, 8), pokemon, target)
	if JS.truthy(damage):
		battle.heal(damage, target, pokemon)
	return null

func on_try_immunity(battle: Variant, target: Variant = null) -> Variant:
	return (not target.hasType("Grass"))
