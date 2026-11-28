extends BattleItem
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(battle.effectState, "started", true)
	JS.call_fn((JS.getp((battle.effect), "onUpdate")), battle, [pokemon])
	return null

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (JS.truthy(JS.getp(battle.effectState, "started")))) or (pokemon.transformed)):
		return null
	if ((((pokemon.hasAbility("protosynthesis")) and (not (battle.field.isWeather("sunnyday"))))) and (pokemon.useItem())):
		pokemon.addVolatile("protosynthesis")
	if ((((pokemon.hasAbility("quarkdrive")) and (not (battle.field.isTerrain("electricterrain"))))) and (pokemon.useItem())):
		pokemon.addVolatile("quarkdrive")
	return null

func on_take_item(battle: Variant, item: Variant = null, source: Variant = null) -> Variant:
	if JS.includes(JS.getp(source.baseSpecies, "tags"), "Paradox"):
		return false
	return true
