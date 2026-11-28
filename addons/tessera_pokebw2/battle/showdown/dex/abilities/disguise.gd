extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damage(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((null if JS.nullish(effect) else JS.getp(effect, "effectType")) == "Move")) and (JS.includes(["mimikyu", "mimikyutotem"], JS.getp(target.species, "id")))):
		battle.add("-activate", target, "ability: Disguise")
		JS.setp(battle.effectState, "busted", true)
		return 0
	return null

func on_critical_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if not (target):
		return null
	if not (JS.includes(["mimikyu", "mimikyutotem"], JS.getp(target.species, "id"))):
		return null
	var hitSub: Variant = ((((JS.truthy(JS.getp(target.volatiles, "substitute"))) and (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "bypasssub")))))) and (not (((JS.getp(move, "infiltrates")) and ((JS.to_num(battle.gen) >= 6))))))
	if hitSub:
		return null
	if not (target.runImmunity(move)):
		return null
	return false

func on_effectiveness(battle: Variant, typeMod: Variant = null, target: Variant = null, type: Variant = null, move: Variant = null) -> Variant:
	if ((not (target)) or ((JS.getp(move, "category") == "Status"))):
		return null
	if not (JS.includes(["mimikyu", "mimikyutotem"], JS.getp(target.species, "id"))):
		return null
	var hitSub: Variant = ((((JS.truthy(JS.getp(target.volatiles, "substitute"))) and (not (JS.truthy(JS.getp(JS.getp(move, "flags"), "bypasssub")))))) and (not (((JS.getp(move, "infiltrates")) and ((JS.to_num(battle.gen) >= 6))))))
	if hitSub:
		return null
	if not (target.runImmunity(move)):
		return null
	return 0

func on_update(battle: Variant, pokemon: Variant = null) -> Variant:
	if ((JS.includes(["mimikyu", "mimikyutotem"], JS.getp(pokemon.species, "id"))) and (JS.truthy(JS.getp(battle.effectState, "busted")))):
		var speciesid: Variant = ("Mimikyu-Busted-Totem" if JS.seq(JS.getp(pokemon.species, "id"), "mimikyutotem") else "Mimikyu-Busted")
		pokemon.formeChange(speciesid, battle.effect, true)
		battle.damage(JS.div(pokemon.baseMaxhp, 8), pokemon, pokemon, battle.dex.species.get_(speciesid))
	return null
