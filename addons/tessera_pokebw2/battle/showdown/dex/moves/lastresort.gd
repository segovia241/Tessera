extends BattleMove
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func on_try(battle: Variant, source: Variant = null) -> Variant:
	if (source.moveSlots.size() < 2):
		return false
	var hasLastResort: Variant = false
	var _it1: Variant = source.moveSlots
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var moveSlot: Variant = _it1[_i2]
		_i2 += 1
		if JS.seq(JS.getp(moveSlot, "id"), "lastresort"):
			hasLastResort = true
			continue
		if not (JS.getp(moveSlot, "used")):
			return false
	return hasLastResort
