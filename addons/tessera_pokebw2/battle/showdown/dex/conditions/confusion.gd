extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "id")), "lockedmove"):
		battle.add("-start", target, "confusion", "[fatigue]")
	elif ((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")) == "Ability"):
		battle.add("-start", target, "confusion", ("[from] ability: " + JS.getp(sourceEffect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-start", target, "confusion")
	var min_: Variant = (3 if JS.seq((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "id")), "axekick") else 2)
	JS.setp(battle.effectState, "time", battle.random(min_, 6))
	return null

func on_end(battle: Variant, target: Variant = null) -> Variant:
	battle.add("-end", target, "confusion")
	return null

func on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.setp(JS.getp(pokemon.volatiles, "confusion"), "time", JS.to_num(JS.getp(JS.getp(pokemon.volatiles, "confusion"), "time")) - 1)
	if not (JS.truthy(JS.getp(JS.getp(pokemon.volatiles, "confusion"), "time"))):
		pokemon.removeVolatile("confusion")
		return null
	battle.add("-activate", pokemon, "confusion")
	if not (battle.randomChance(33, 100)):
		return null
	battle.activeTarget = pokemon
	var damage: Variant = battle.actions.getConfusionDamage(pokemon, 40)
	if (not (JS.type_of(damage) == "number")):
		JS.throw_error(JS.error("Confusion damage not dealt", "Error"))
		return null
	var activeMove: Variant = {"id": JS.call_fn(battle.toID, battle, ["confused"]), "effectType": "Move", "type": "???"}
	battle.damage(damage, pokemon, pokemon, activeMove)
	return false
