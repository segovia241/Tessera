extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var move: Variant = target.lastMove
	if ((((((source.transformed) or (not (JS.truthy(move))))) or (JS.truthy(JS.getp(JS.getp(move, "flags"), "failmimic"))))) or (JS.includes(source.moves, JS.getp(move, "id")))):
		return false
	if ((JS.getp(move, "isZ")) or (JS.getp(move, "isMax"))):
		return false
	var mimicIndex: Variant = JS.index_of(source.moves, "mimic")
	if (mimicIndex < 0):
		return false
	JS.setp(source.moveSlots, mimicIndex, {"move": JS.getp(move, "name"), "id": JS.getp(move, "id"), "pp": JS.getp(move, "pp"), "maxpp": JS.getp(move, "pp"), "target": JS.getp(move, "target"), "disabled": false, "used": false, "virtual": true})
	battle.add("-start", source, "Mimic", JS.getp(move, "name"))
	return null
