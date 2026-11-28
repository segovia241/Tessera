extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_hit(battle: Variant, target: Variant = null, source: Variant = null) -> Variant:
	var move: Variant = target.lastMove
	if ((((source.transformed) or (not (JS.truthy(move))))) or (JS.includes(source.moves, JS.getp(move, "id")))):
		return false
	if ((((JS.truthy(JS.getp(JS.getp(move, "flags"), "nosketch"))) or (JS.getp(move, "isZ")))) or (JS.getp(move, "isMax"))):
		return false
	var sketchIndex: Variant = JS.index_of(source.moves, "sketch")
	if (sketchIndex < 0):
		return false
	var sketchedMove: Variant = {"move": JS.getp(move, "name"), "id": JS.getp(move, "id"), "pp": JS.getp(move, "pp"), "maxpp": JS.getp(move, "pp"), "target": JS.getp(move, "target"), "disabled": false, "used": false}
	JS.setp(source.moveSlots, sketchIndex, sketchedMove)
	JS.setp(source.baseMoveSlots, sketchIndex, sketchedMove)
	battle.add("-activate", source, "move: Sketch", JS.getp(move, "name"))
	return null
