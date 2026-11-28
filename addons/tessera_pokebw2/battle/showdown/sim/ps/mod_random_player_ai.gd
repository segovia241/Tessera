class_name PSRandomPlayerAiMod
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static func range_(start: Variant = null, end: Variant = null, step: Variant = null) -> Variant:
	if step == null:
		step = 1
	if (end == null):
		end = start
		start = 0
	var result: Variant = []
	while (start <= end):
		result.append(start)
		start = start + step
	return result
