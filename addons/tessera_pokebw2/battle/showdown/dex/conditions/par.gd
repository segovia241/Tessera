extends BattleCondition
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_start(battle: Variant, target: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if ((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")) == "Ability"):
		battle.add("-status", target, "par", ("[from] ability: " + JS.getp(sourceEffect, "name")), ("[of] " + JS.string(source)))
	else:
		battle.add("-status", target, "par")
	return null

func on_modify_spe(battle: Variant, spe: Variant = null, pokemon: Variant = null) -> Variant:
	spe = battle.finalModify(spe)
	if not (pokemon.hasAbility("quickfeet")):
		spe = JS.floor_(JS.div((spe * 50), 100))
	return spe

func on_before_move(battle: Variant, pokemon: Variant = null) -> Variant:
	if battle.randomChance(1, 4):
		battle.add("cant", pokemon, "par")
		return false
	return null
