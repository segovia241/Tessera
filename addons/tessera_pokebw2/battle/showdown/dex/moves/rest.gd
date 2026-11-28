extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if ((JS.seq(source.status, "slp")) or (source.hasAbility("comatose"))):
		return false
	if JS.seq(source.hp, source.maxhp):
		battle.add("-fail", source, "heal")
		return JS.NULL
	if source.hasAbility("insomnia"):
		battle.add("-fail", source, "[from] ability: Insomnia", ("[of] " + JS.string(source)))
		return JS.NULL
	if source.hasAbility("vitalspirit"):
		battle.add("-fail", source, "[from] ability: Vital Spirit", ("[of] " + JS.string(source)))
		return JS.NULL
	return null

func on_hit(battle: Variant, target: Variant = null, source: Variant = null, move: Variant = null) -> Variant:
	var result: Variant = target.setStatus("slp", source, move)
	if not (result):
		return result
	JS.setp(target.statusState, "time", 3)
	JS.setp(target.statusState, "startTime", 3)
	battle.heal(target.maxhp)
	return null
