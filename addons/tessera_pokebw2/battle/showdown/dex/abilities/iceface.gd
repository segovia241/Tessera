extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((battle.field.isWeather(["hail", "snowscape"])) and (JS.seq(JS.getp(pokemon.species, "id"), "eiscuenoice"))):
		battle.add("-activate", pokemon, "ability: Ice Face")
		JS.setp(battle.effectState, "busted", false)
		pokemon.formeChange("Eiscue", battle.effect, true)
	return null

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move")) and ((JS.getp(effect, "category") == "Physical")))) and (JS.seq(JS.getp(target.species, "id"), "eiscue"))):
		battle.add("-activate", target, "ability: Ice Face")
		JS.setp(battle.effectState, "busted", true)
		return 0
	return null

func on_critical_hit(battle: Variant, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if not (target):
		return null
	if (((not (JS.getp(move, "category") == "Physical"))) or ((not JS.seq(JS.getp(target.species, "id"), "eiscue")))):
		return null
	if ((JS.truthy(JS.getp(target.volatiles, "substitute"))) and (not (((JS.truthy(JS.getp(JS.getp(move, "flags"), "bypasssub"))) or (JS.getp(move, "infiltrates")))))):
		return null
	if not (target.runImmunity(move)):
		return null
	return false

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if not (target):
		return null
	if (((not (JS.getp(move, "category") == "Physical"))) or ((not JS.seq(JS.getp(target.species, "id"), "eiscue")))):
		return null
	var hitSub: Variant = ((((JS.truthy(JS.getp(target.volatiles, "substitute"))) and (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "bypasssub")))))) and (not (((JS.getp(move, "infiltrates")) and ((JS.to_num(battle.gen) >= 6))))))
	if hitSub:
		return null
	if not (target.runImmunity(move)):
		return null
	return 0

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.seq(JS.getp(pokemon.species, "id"), "eiscue")) and (JS.truthy(JS.getp(battle.effectState, "busted")))):
		pokemon.formeChange("Eiscue-Noice", battle.effect, true)
	return null

func on_weather_change(battle: Variant, pokemon: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if (null if JS.nullish((sourceEffect)) else JS.getp((sourceEffect), "suppressWeather")):
		return null
	if not (JS.truthy(pokemon.hp)):
		return null
	if ((battle.field.isWeather(["hail", "snowscape"])) and (JS.seq(JS.getp(pokemon.species, "id"), "eiscuenoice"))):
		battle.add("-activate", pokemon, "ability: Ice Face")
		JS.setp(battle.effectState, "busted", false)
		pokemon.formeChange("Eiscue", battle.effect, true)
	return null
