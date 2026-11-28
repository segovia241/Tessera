extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(pokemon.volatiles, "confusion")):
		battle.add("-activate", pokemon, "ability: Own Tempo")
		pokemon.removeVolatile("confusion")
	return null

func on_try_add_volatile(battle: Variant, status: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.seq(JS.getp(status, "id"), "confusion"):
		return JS.NULL
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.seq((null if JS.nullish(move) else JS.getp(move, "volatileStatus")), "confusion"):
		battle.add("-immune", target, "confusion", "[from] ability: Own Tempo")
	return null

func on_try_boost(battle: Variant, boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (((JS.getp(effect, "name") == "Intimidate")) and (JS.truthy(JS.getp(boost, "atk")))):
		JS.del(boost, "atk")
		battle.add("-fail", target, "unboost", "atk", "[from] ability: Own Tempo", ("[of] " + JS.string(target)))
	return null
