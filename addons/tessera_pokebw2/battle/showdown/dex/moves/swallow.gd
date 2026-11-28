extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if (JS.getp(move, "sourceEffect") == "snatch"):
		return null
	return (not not (JS.truthy(JS.getp(source.volatiles, "stockpile"))))

func on_hit(battle: Variant, pokemon: Variant = null) -> Variant:
	var layers: Variant = ((null if JS.nullish(JS.getp(pokemon.volatiles, "stockpile")) else JS.getp(JS.getp(pokemon.volatiles, "stockpile"), "layers")) if JS.truthy((null if JS.nullish(JS.getp(pokemon.volatiles, "stockpile")) else JS.getp(JS.getp(pokemon.volatiles, "stockpile"), "layers"))) else 1)
	var healAmount: Variant = [0.25, 0.5, 1]
	var success: Variant = (not not (JS.truthy(battle.heal(battle.modify(pokemon.maxhp, JS.getp(healAmount, (JS.to_num(layers) - 1)))))))
	if not (success):
		battle.add("-fail", pokemon, "heal")
	pokemon.removeVolatile("stockpile")
	return (success if (success) else battle.NOT_FAIL)
