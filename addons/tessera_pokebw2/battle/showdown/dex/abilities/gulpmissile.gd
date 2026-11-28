extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_damaging_hit(battle: Variant, damage: Variant = null, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	if ((((not (JS.truthy(source.hp))) or (not (source.isActive)))) or (JS.truthy(target.isSemiInvulnerable()))):
		return null
	if JS.includes(["cramorantgulping", "cramorantgorging"], JS.getp(target.species, "id")):
		battle.damage(JS.div(source.baseMaxhp, 4), source, target)
		if JS.seq(JS.getp(target.species, "id"), "cramorantgulping"):
			battle.boost({"def": -1}, source, target, JS.NULL, true)
		else:
			source.trySetStatus("par", target, move)
		target.formeChange("cramorant", move)
	return null

func on_source_try_primary_hit(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((((JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "surf")) and (source.hasAbility("gulpmissile")))) and ((JS.getp(source.species, "name") == "Cramorant"))):
		var forme: Variant = ("cramorantgorging" if (JS.to_num(source.hp) <= JS.div(source.maxhp, 2)) else "cramorantgulping")
		source.formeChange(forme, effect)
	return null
