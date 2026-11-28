extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.singleEvent("WeatherChange", battle.effect, battle.effectState, pokemon)
	return null

func on_weather_change(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.field.isWeather("sunnyday"):
		pokemon.addVolatile("protosynthesis")
	elif ((not (JS.truthy((null if JS.nullish(JS.getp(pokemon.volatiles, "protosynthesis")) else JS.getp(JS.getp(pokemon.volatiles, "protosynthesis"), "fromBooster"))))) and (not (battle.field.isWeather("sunnyday")))):
		pokemon.removeVolatile("protosynthesis")
	return null

func on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	JS.del(JS.getp(pokemon, "volatiles"), "protosynthesis")
	battle.add("-end", pokemon, "Protosynthesis", "[silent]")
	return null

func condition__on_start(battle: Variant, pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((null if JS.nullish(effect) else JS.getp(effect, "name")) == "Booster Energy"):
		JS.setp(battle.effectState, "fromBooster", true)
		battle.add("-activate", pokemon, "ability: Protosynthesis", "[fromitem]")
	else:
		battle.add("-activate", pokemon, "ability: Protosynthesis")
	JS.setp(battle.effectState, "bestStat", pokemon.getBestStat(false, true))
	battle.add("-start", pokemon, ("protosynthesis" + JS.string(JS.getp(battle.effectState, "bestStat"))))
	return null

func condition__on_modify_atk(battle: Variant, atk: Variant = null, pokemon: Variant = null) -> Variant:
	if (((not JS.seq(JS.getp(battle.effectState, "bestStat"), "atk"))) or (pokemon.ignoringAbility())):
		return null
	battle.debug("Protosynthesis atk boost")
	return battle.chainModify([5325, 4096])

func condition__on_modify_def(battle: Variant, def: Variant = null, pokemon: Variant = null) -> Variant:
	if (((not JS.seq(JS.getp(battle.effectState, "bestStat"), "def"))) or (pokemon.ignoringAbility())):
		return null
	battle.debug("Protosynthesis def boost")
	return battle.chainModify([5325, 4096])

func condition__on_modify_sp_a(battle: Variant, spa: Variant = null, pokemon: Variant = null) -> Variant:
	if (((not JS.seq(JS.getp(battle.effectState, "bestStat"), "spa"))) or (pokemon.ignoringAbility())):
		return null
	battle.debug("Protosynthesis spa boost")
	return battle.chainModify([5325, 4096])

func condition__on_modify_sp_d(battle: Variant, spd: Variant = null, pokemon: Variant = null) -> Variant:
	if (((not JS.seq(JS.getp(battle.effectState, "bestStat"), "spd"))) or (pokemon.ignoringAbility())):
		return null
	battle.debug("Protosynthesis spd boost")
	return battle.chainModify([5325, 4096])

func condition__on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	if (((not JS.seq(JS.getp(battle.effectState, "bestStat"), "spe"))) or (pokemon.ignoringAbility())):
		return null
	battle.debug("Protosynthesis spe boost")
	return battle.chainModify(1.5)

func condition__on_end(battle: Variant, pokemon: Variant = null) -> Variant:
	battle.add("-end", pokemon, "Protosynthesis")
	return null
