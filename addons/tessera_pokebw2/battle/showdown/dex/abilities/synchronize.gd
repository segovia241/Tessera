extends BattleAbility
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_after_set_status(battle: Variant, status: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if ((not (source)) or (JS.seq(source, target))):
		return null
	if JS.seq((null if JS.nullish(effect) else JS.getp(effect, "id")), "toxicspikes"):
		return null
	if ((JS.seq(JS.getp(status, "id"), "slp")) or (JS.seq(JS.getp(status, "id"), "frz"))):
		return null
	battle.add("-activate", target, "ability: Synchronize")
	source.trySetStatus(status, target, {"status": JS.getp(status, "id"), "id": "synchronize"})
	return null
