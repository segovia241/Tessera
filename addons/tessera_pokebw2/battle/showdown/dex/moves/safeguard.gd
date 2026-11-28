extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func condition__duration_callback(battle: Variant, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-activate", source, "ability: Persistent", "[move] Safeguard")
		return 7
	return 5

func condition__on_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((not (JS.truthy(effect))) or (not (source))):
		return null
	if JS.seq(JS.getp(effect, "id"), "yawn"):
		return null
	if (((((JS.getp(effect, "effectType") == "Move")) and (JS.getp(effect, "infiltrates")))) and (not (target.isAlly(source)))):
		return null
	if (not JS.seq(target, source)):
		battle.debug("interrupting setStatus")
		if ((JS.seq(JS.getp(effect, "id"), "synchronize")) or ((((JS.getp(effect, "effectType") == "Move")) and (not (JS.truthy(JS.getp(effect, "secondaries"))))))):
			battle.add("-activate", target, "move: Safeguard")
		return JS.NULL
	return null

func condition__on_try_add_volatile(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((not (JS.truthy(effect))) or (not (source))):
		return null
	if (((((JS.getp(effect, "effectType") == "Move")) and (JS.getp(effect, "infiltrates")))) and (not (target.isAlly(source)))):
		return null
	if ((((JS.seq(JS.getp(status, "id"), "confusion")) or (JS.seq(JS.getp(status, "id"), "yawn")))) and ((not JS.seq(target, source)))):
		if (((JS.getp(effect, "effectType") == "Move")) and (not (JS.truthy(JS.getp(effect, "secondaries"))))):
			battle.add("-activate", target, "move: Safeguard")
		return JS.NULL
	return null

func condition__on_side_start(battle: Variant, side: Variant = null, source: Variant = null) -> Variant:
	if (null if JS.nullish(source) else source.hasAbility("persistent")):
		battle.add("-sidestart", side, "Safeguard", "[persistent]")
	else:
		battle.add("-sidestart", side, "Safeguard")
	return null

func condition__on_side_end(battle: Variant, side: Variant = null) -> Variant:
	battle.add("-sideend", side, "Safeguard")
	return null
