extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_eat_item(battle: Variant, item: Variant = null, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((JS.getp(item, "isBerry")) and (((not (JS.truthy(effect))) or (not (JS.includes(["bugbite", "pluck"], JS.getp(effect, "id"))))))):
		JS.setp(battle.effectState, "berry", item)
		JS.setp(battle.effectState, "counter", 2)
		if not (JS.truthy(battle.queue.peek())):
			JS.setp(battle.effectState, "counter", JS.to_num(JS.getp(battle.effectState, "counter")) - 1)
	return null

func on_residual(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((not (JS.truthy(JS.getp(battle.effectState, "berry")))) or (not (JS.truthy(pokemon.hp)))):
		return null
	JS.setp(battle.effectState, "counter", JS.to_num(JS.getp(battle.effectState, "counter")) - 1)
	if (JS.to_num(JS.getp(battle.effectState, "counter")) <= 0):
		var item: Variant = JS.getp(battle.effectState, "berry")
		battle.add("-activate", pokemon, "ability: Cud Chew")
		battle.add("-enditem", pokemon, JS.getp(item, "name"), "[eat]")
		if JS.truthy(battle.singleEvent("Eat", item, JS.NULL, pokemon, JS.NULL, JS.NULL)):
			battle.runEvent("EatItem", pokemon, JS.NULL, JS.NULL, item)
		if JS.truthy(JS.getp(item, "onEat")):
			pokemon.ateBerry = true
		JS.del(battle.effectState, "berry")
		JS.del(battle.effectState, "counter")
	return null
