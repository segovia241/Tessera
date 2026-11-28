extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_prepare_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	return (not pokemon.removeVolatile("destinybond"))

func condition__on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-singlemove", pokemon, "Destiny Bond")
	return null

func condition__on_faint(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((not (JS.truthy((null if JS.nullish(source) else source.hp)))) or (not (JS.truthy(effect))))) or (target.isAlly(source))):
		return null
	if (((JS.getp(effect, "effectType") == "Move")) and (not (JS.truthy(JS.getp(JS.getp(effect, "flags"), "futuremove"))))):
		if JS.truthy(JS.getp(source.volatiles, "dynamax")):
			battle.add("-hint", "Dynamaxed Pokémon are immune to Destiny Bond.")
			return null
		battle.add("-activate", target, "move: Destiny Bond")
		source.faint()
	return null

func condition__on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if JS.seq(JS.getp(move, "id"), "destinybond"):
		return null
	battle.debug("removing Destiny Bond before attack")
	pokemon.removeVolatile("destinybond")
	return null

func condition__on_move_aborted(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	pokemon.removeVolatile("destinybond")
	return null
