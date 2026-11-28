extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if not (JS.truthy(target.lastMoveUsed)):
		return false
	var possibleTypes: Variant = []
	var attackType: Variant = JS.getp(target.lastMoveUsed, "type")
	var _it1: Variant = battle.dex.types.names()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var typeName: Variant = _it1[_i2]
		_i2 += 1
		if source.hasType(typeName):
			continue
		var typeCheck: Variant = JS.getp(JS.getp(battle.dex.types.get_(typeName), "damageTaken"), attackType)
		if ((JS.seq(typeCheck, 2)) or (JS.seq(typeCheck, 3))):
			possibleTypes.append(typeName)
	if not (JS.truthy(possibleTypes.size())):
		return false
	var randomType: Variant = battle.sample(possibleTypes)
	if not (source.setType(randomType)):
		return false
	battle.add("-start", source, "typechange", randomType)
	return null
