extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "turns", 3)
	pokemon.removeVolatile("minimize")
	pokemon.removeVolatile("substitute")
	if JS.truthy(JS.getp(pokemon.volatiles, "torment")):
		JS.del(pokemon.volatiles, "torment")
		battle.add("-end", pokemon, "Torment", "[silent]")
	if ((JS.includes(["cramorantgulping", "cramorantgorging"], JS.getp(pokemon.species, "id"))) and (not (pokemon.transformed))):
		pokemon.formeChange("cramorant")
	battle.add("-start", pokemon, "Dynamax", ("Gmax" if pokemon.gigantamax else ""))
	if (JS.getp(pokemon.baseSpecies, "name") == "Shedinja"):
		return null
	var ratio: Variant = (1.5 + ((pokemon.dynamaxLevel * 0.05)))
	pokemon.maxhp = JS.floor_((pokemon.maxhp * ratio))
	pokemon.hp = JS.floor_((pokemon.hp * ratio))
	battle.add("-heal", pokemon, pokemon.getHealth, "[silent]")
	return null

func on_try_add_volatile(battle: Variant, status: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "flinch"):
		return JS.NULL
	return null

func on_before_switch_out(battle: Variant, pokemon: Variant = null) -> Variant:
	pokemon.removeVolatile("dynamax")
	return null

func on_source_modify_damage(battle: Variant, damage: Variant = null, source: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((((JS.seq(JS.getp(move, "id"), "behemothbash")) or (JS.seq(JS.getp(move, "id"), "behemothblade")))) or (JS.seq(JS.getp(move, "id"), "dynamaxcannon"))):
		return battle.chainModify(2)
	return null

func on_drag_out(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-block", pokemon, "Dynamax")
	return JS.NULL

func on_residual(battle: Variant) -> Variant:
	JS.setp(battle.effectState, "turns", JS.to_num(JS.getp(battle.effectState, "turns")) - 1)
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Dynamax")
	if (JS.getp(pokemon.baseSpecies, "name") == "Shedinja"):
		return null
	pokemon.hp = pokemon.getUndynamaxedHP()
	pokemon.maxhp = pokemon.baseMaxhp
	battle.add("-heal", pokemon, pokemon.getHealth, "[silent]")
	return null
