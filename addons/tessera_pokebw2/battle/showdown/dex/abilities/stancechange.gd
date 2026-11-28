extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_modify_move(battle: Variant, move: Variant = null, attacker: Variant = null, defender: Variant = null) -> Variant:
	if (((not (JS.getp(attacker.species, "baseSpecies") == "Aegislash"))) or (attacker.transformed)):
		return null
	if (((JS.getp(move, "category") == "Status")) and ((not JS.seq(JS.getp(move, "id"), "kingsshield")))):
		return null
	var targetForme: Variant = (("Aegislash" if JS.seq(JS.getp(move, "id"), "kingsshield") else "Aegislash-Blade"))
	if (not JS.seq(JS.getp(attacker.species, "name"), targetForme)):
		attacker.formeChange(targetForme)
	return null
