extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if ((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")) == "Ability"):
		battle.add("-status", target, "frz", ("[from] ability: " + JS.getp(sourceEffect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-status", target, "frz")
	if (((JS.getp(target.species, "name") == "Shaymin-Sky")) and ((JS.getp(target.baseSpecies, "baseSpecies") == "Shaymin"))):
		target.formeChange("Shaymin", battle.effect, true)
	return null

func on_before_move(battle: Variant, pokemon: Variant = null, target: Variant = null, move: Variant = null) -> Variant:
	if ((JS.truthy(JS.getp(JS.getp(move, "flags"), "defrost"))) and (not (((JS.seq(JS.getp(move, "id"), "burnup")) and (not (pokemon.hasType("Fire"))))))):
		return null
	if battle.randomChance(1, 5):
		pokemon.cureStatus()
		return null
	battle.add("cant", pokemon, "frz")
	return false

func on_modify_move(battle: Variant, move: Variant = null, pokemon: Variant = null) -> Variant:
	if JS.truthy(JS.getp(JS.getp(move, "flags"), "defrost")):
		battle.add("-curestatus", pokemon, "frz", ("[from] move: " + JS.string(move)))
		pokemon.clearStatus()
	return null

func on_after_move_secondary(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if JS.getp(move, "thawsTarget"):
		target.cureStatus()
	return null

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if (((((JS.getp(move, "type") == "Fire")) and ((not (JS.getp(move, "category") == "Status"))))) and ((not JS.seq(JS.getp(move, "id"), "polarflare")))):
		target.cureStatus()
	return null
