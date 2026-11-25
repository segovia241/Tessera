class_name PSRandomPlayerAiMod
extends RefCounted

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
