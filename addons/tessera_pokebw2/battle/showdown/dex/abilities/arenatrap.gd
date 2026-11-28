extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_foe_trap_pokemon(battle: Variant, pokemon: Variant = null) -> Variant:
	if not (pokemon.isAdjacent(JS.getp(battle.effectState, "target"))):
		return null
	if pokemon.isGrounded():
		pokemon.tryTrap(true)
	return null

func on_foe_maybe_trap_pokemon(battle: Variant, pokemon: Variant = null, source: Variant = null) -> Variant:
	if not (source):
		source = JS.getp(battle.effectState, "target")
	if ((not (source)) or (not (pokemon.isAdjacent(source)))):
		return null
	if pokemon.isGrounded((not pokemon.knownType)):
		pokemon.maybeTrapped = true
	return null
