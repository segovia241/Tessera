class_name BattleEventEffect
extends BattleDexEntry

@export var effects: Array[BattleEffect] = []
@export var event_priorities: Dictionary[StringName, int] = {}
@export var event_constants: Dictionary[StringName, Variant] = {}
@export var pending_callbacks: PackedStringArray = PackedStringArray()


func get_effect_type() -> String:
	return "Condition"


func get_event_handlers(event: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var method: StringName = BattleEvents.method_name(event)
	if method.is_empty():
		push_error("Unknown battle event: %s" % event)
		return out
	if has_method(method):
		out.append(_handler(self, method, null, false, event_priorities, event))
	elif event_constants.has(event):
		out.append(_handler(self, &"", event_constants[event], true, event_priorities, event))
	for e: BattleEffect in effects:
		if e != null and e.has_method(method):
			var prio: Dictionary = event_priorities.duplicate()
			prio.merge(e.event_priorities, true)
			out.append(_handler(e, method, null, false, prio, event))
	return out


func has_event_handler(event: StringName) -> bool:
	return not get_event_handlers(event).is_empty()


func find_unknown_handlers() -> PackedStringArray:
	var bad: PackedStringArray = PackedStringArray()
	var owners: Array = [self]
	owners.append_array(effects)
	for o: Variant in owners:
		if o == null:
			continue
		var s: Script = (o as Object).get_script()
		if s == null:
			continue
		for m: Dictionary in s.get_script_method_list():
			var mname: String = m["name"]
			if (mname.begins_with("on_") or mname.ends_with("_callback")) and not BattleEvents.is_method(mname):
				bad.append("%s.%s" % [s.resource_path.get_file(), mname])
	return bad


static func _handler(owner: Object, method: StringName, constant: Variant, has_constant: bool,
		prio: Dictionary, event: StringName) -> Dictionary:
	return {
		"owner": owner,
		"method": method,
		"constant": constant,
		"has_constant": has_constant,
		"priority": prio.get(StringName(event + "Priority"), null),
		"order": prio.get(StringName(event + "Order"), null),
		"sub_order": prio.get(StringName(event + "SubOrder"), null),
	}
