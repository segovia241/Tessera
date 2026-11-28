extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	if ((source.species) and (((JS.seq(JS.getp(source.species, "num"), 493)) or (JS.seq(JS.getp(source.species, "num"), 773))))):
		return false
	if source.terastallized:
		return false
	var oldApparentType: Variant = source.apparentType
	var _f1: Variant = func(type: Variant = null) -> Variant:
		return (not (type == "???"))
	var newBaseTypes: Variant = JS.filter(target.getTypes(true), _f1)
	if not (JS.truthy(newBaseTypes.size())):
		if target.addedType:
			newBaseTypes = ["Normal"]
		else:
			return false
	battle.add("-start", source, "typechange", "[from] move: Reflect Type", ("[of] " + JS.string(target)))
	source.setType(newBaseTypes)
	source.addedType = target.addedType
	source.knownType = ((target.isAlly(source)) and (target.knownType))
	if not (source.knownType):
		source.apparentType = oldApparentType
	return null
