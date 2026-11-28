class_name BattleDexSchema
extends RefCounted

const FIELDS: Dictionary = {
	"types": {"damageTaken": "damage_taken", "HPivs": "hp_ivs", "HPdvs": "hp_dvs"},
	"natures": {"plus": "plus", "minus": "minus"},
	"abilities": {"rating": "rating", "flags": "@flags", "suppressWeather": "suppress_weather", "condition": "@condition"},
	"items": {
		"isBerry": "is_berry", "isGem": "is_gem", "isPokeball": "is_pokeball", "isChoice": "is_choice",
		"isPrimalOrb": "is_primal_orb", "ignoreKlutz": "ignore_klutz", "fling": "fling", "naturalGift": "@naturalGift",
		"megaStone": "mega_stone", "itemUser": "item_user", "forcedForme": "forced_forme", "zMove": "@itemZMove",
		"zMoveFrom": "z_move_from", "zMoveType": "z_move_type", "boosts": "boosts", "condition": "@condition", "tags": "tags",
	},
	"conditions": {"effectType": "effect_type", "duration": "duration", "counterMax": "counter_max", "noCopy": "no_copy"},
	"moves": {
		"type": "@type", "category": "category", "basePower": "base_power", "accuracy": "@accuracy", "pp": "pp",
		"noPPBoosts": "no_pp_boosts", "priority": "priority", "target": "target", "flags": "@flags", "critRatio": "crit_ratio",
		"secondary": "@secondary", "secondaries": "@secondaries", "self": "@self", "boosts": "boosts", "selfBoost": "@selfBoost",
		"status": "status", "volatileStatus": "volatile_status", "sideCondition": "side_condition",
		"slotCondition": "slot_condition", "pseudoWeather": "pseudo_weather", "weather": "weather", "terrain": "terrain",
		"drain": "drain", "recoil": "recoil", "heal": "heal", "multihit": "@multihit", "selfSwitch": "@boolString:self_switch",
		"forceSwitch": "force_switch", "selfdestruct": "selfdestruct", "ohko": "@boolString:ohko", "condition": "@condition",
		"isZ": "@isZ", "isMax": "@isMax", "zMove": "@zMove", "maxMove": "@maxMove",
	},
	"species": {
		"types": "@types", "baseStats": "base_stats", "abilities": "@abilities", "weightkg": "weight_kg", "heightm": "height_m",
		"color": "color", "gender": "gender", "genderRatio": "gender_ratio", "eggGroups": "egg_groups", "tags": "tags",
		"baseSpecies": "base_species", "forme": "forme", "baseForme": "base_forme", "otherFormes": "other_formes",
		"changesFrom": "changes_from", "requiredItem": "required_item", "requiredItems": "required_items",
		"requiredAbility": "required_ability", "requiredMove": "required_move", "requiredTeraType": "required_tera_type",
		"canGigantamax": "can_gigantamax", "cannotDynamax": "cannot_dynamax", "prevo": "prevo", "evos": "evos",
		"evoLevel": "evo_level", "evoType": "evo_type", "evoItem": "evo_item", "evoMove": "evo_move",
		"evoCondition": "evo_condition",
	},
}
const REQUIRED: Dictionary = {
	"moves": ["num", "accuracy", "basePower", "category", "name", "pp", "priority", "flags", "target", "type"],
	"abilities": ["flags", "name", "rating", "num"],
	"items": ["name", "num", "gen"],
	"species": ["name", "num", "types", "baseStats", "abilities", "heightm", "weightkg", "color"],
	"natures": ["name"],
	"types": ["damageTaken"],
	"conditions": [],
}

const FORMATS_DATA_FIELDS: Dictionary = {"tier": "tier", "doublesTier": "doubles_tier", "natDexTier": "nat_dex_tier"}
const BASE_FIELDS: Dictionary = {"name": "name", "num": "num", "gen": "gen", "isNonstandard": "is_nonstandard"}

const SCRIPTS: Dictionary[String, String] = {
	"types": "res://addons/tessera_pokebw2/battle/showdown/data/battle_type.gd",
	"natures": "res://addons/tessera_pokebw2/battle/showdown/data/battle_nature.gd",
	"abilities": "res://addons/tessera_pokebw2/battle/showdown/data/battle_ability.gd",
	"items": "res://addons/tessera_pokebw2/battle/showdown/data/battle_item.gd",
	"conditions": "res://addons/tessera_pokebw2/battle/showdown/data/battle_condition.gd",
	"moves": "res://addons/tessera_pokebw2/battle/showdown/data/battle_move.gd",
	"species": "res://addons/tessera_pokebw2/battle/showdown/data/battle_species.gd",
}

static var _defaults: Dictionary = {}


static func release() -> void:
	_defaults = {}


static func to_resource(table: String, id: String, raw: Dictionary, res: BattleDexEntry, events: Dictionary, ref: Callable) -> void:
	res.id = StringName(id)
	res.raw_keys = PackedStringArray(raw.keys())
	res.key_order.clear()
	for key: Variant in raw:
		_record_order(res.key_order, key, raw[key])
	var fields: Dictionary = FIELDS[table]
	for key: Variant in raw:
		var v: Variant = raw[key]
		if BASE_FIELDS.has(key):
			if not _assign(res, BASE_FIELDS[key], v):
				res.extra[key] = v
			continue
		if fields.has(key):
			var spec: String = fields[key]
			if spec.begins_with("@"):
				if not _special_in(table, spec.substr(1), key, v, res, events, ref):
					res.extra[key] = v
			elif not _assign(res, spec, v):
				res.extra[key] = v
			continue
		_generic_in(res, key, v, events)


static func _generic_in(res: Object, key: String, v: Variant, events: Dictionary) -> void:
	if res is BattleEventEffect:
		if events.has(key) and not (v is Dictionary):
			res.event_constants[StringName(key)] = v
			return
		for sfx: String in ["SubOrder", "Order", "Priority"]:
			if key.begins_with("on") and key.ends_with(sfx) and events.has(key.left(key.length() - sfx.length())) and (v is int or v is float) and float(v) == floorf(v):
				res.event_priorities[StringName(key)] = int(v)
				return
	res.extra[key] = v


static func _assign(res: Object, prop: String, v: Variant) -> bool:
	var cur: Variant = res.get(prop)
	match typeof(cur):
		TYPE_BOOL:
			if v is bool:
				res.set(prop, v)
				return true
		TYPE_INT:
			if (v is int) or (v is float and v == floorf(v)):
				res.set(prop, int(v))
				return true
		TYPE_FLOAT:
			if v is int or v is float:
				res.set(prop, float(v))
				return true
		TYPE_STRING:
			if v is String:
				res.set(prop, v)
				return true
		TYPE_STRING_NAME:
			if v is String:
				res.set(prop, StringName(v))
				return true
		TYPE_PACKED_STRING_ARRAY:
			if v is Array and v.all(func(x: Variant) -> bool: return x is String):
				res.set(prop, PackedStringArray(v))
				return true
		TYPE_PACKED_INT32_ARRAY:
			if v is Array and v.all(func(x: Variant) -> bool: return (x is int) or (x is float and x == floorf(x))):
				res.set(prop, PackedInt32Array(v))
				return true
		TYPE_DICTIONARY:
			if v is Dictionary:
				var typed: Dictionary = cur
				if typed.is_typed():
					var tmp: Dictionary = typed.duplicate()
					tmp.clear()
					for k: Variant in v:
						var val: Variant = v[k]
						if typed.get_typed_value_builtin() == TYPE_INT:
							if not ((val is int) or (val is float and val == floorf(val))):
								return false
							val = int(val)
						elif typed.get_typed_value_builtin() == TYPE_FLOAT:
							if not (val is int or val is float):
								return false
							val = float(val)
						elif typed.get_typed_value_builtin() == TYPE_STRING:
							if not (val is String):
								return false
						elif typed.get_typed_value_builtin() == TYPE_PACKED_STRING_ARRAY:
							if not (val is Array):
								return false
							val = PackedStringArray(val)
						tmp[k] = val
					typed.clear()
					typed.merge(tmp)
				else:
					res.set(prop, v.duplicate(true))
				return true
	return false


static func _special_in(_table: String, kind: String, _key: String, v: Variant, res: Object, events: Dictionary, ref: Callable) -> bool:
	match kind:
		"flags":
			if not (v is Dictionary) or not v.values().all(func(x: Variant) -> bool: return x is int or x is float and x == 1):
				return false
			res.flags = PackedStringArray(v.keys())
			return true
		"type":
			var t: Variant = ref.call("types", v)
			if t == null:
				return false
			res.type = t
			return true
		"types":
			if not (v is Array):
				return false
			var arr: Array[BattleType] = []
			for name: Variant in v:
				var t2: Variant = ref.call("types", name)
				if t2 == null:
					return false
				arr.append(t2)
			res.types = arr
			return true
		"abilities":
			if not (v is Dictionary):
				return false
			var ab: Dictionary[String, BattleAbility] = {}
			for slot: Variant in v:
				var a: Variant = ref.call("abilities", v[slot])
				if a == null:
					return false
				ab[slot] = a
			res.abilities = ab
			return true
		"accuracy":
			if v is bool and v:
				res.always_hits = true
				res.accuracy = 0
				return true
			if (v is int or v is float) and v == floorf(v):
				res.always_hits = false
				res.accuracy = int(v)
				return true
			return false
		"secondary":
			if not (v is Dictionary):
				return false
			var sec: Variant = _secondary_in(v, events)
			if sec == null:
				return false
			var one: Array[BattleSecondary] = [sec]
			res.secondaries = one
			res.single_secondary = true
			return true
		"secondaries":
			if not (v is Array):
				return false
			var list: Array[BattleSecondary] = []
			for s: Variant in v:
				var sec2: Variant = _secondary_in(s, events) if s is Dictionary else null
				if sec2 == null:
					return false
				list.append(sec2)
			res.secondaries = list
			res.single_secondary = false
			return true
		"self":
			if not (v is Dictionary):
				return false
			var se: Variant = _secondary_in(v, events)
			if se == null:
				return false
			res.self_effect = se
			return true
		"selfBoost":
			if not (v is Dictionary) or v.size() != 1 or not v.has("boosts"):
				return false
			return _assign(res, "self_boost", v["boosts"])
		"multihit":
			if (v is int or v is float) and v == floorf(v):
				res.multihit = PackedInt32Array([int(v)])
				return true
			return _assign(res, "multihit", v)
		"condition":
			if not (v is Dictionary):
				return false
			var cond: BattleCondition = load(SCRIPTS["conditions"]).new()
			to_resource("conditions", "", v, cond, events, ref)
			res.condition = cond
			return true
		"isZ":
			if v is String:
				res.is_z = true
				res.z_crystal = v
				return true
			if v is bool:
				res.is_z = v
				return true
			return false
		"isMax":
			if v is String:
				res.is_max = true
				res.max_pokemon = v
				return true
			if v is bool:
				res.is_max = v
				return true
			return false
		"zMove":
			if not (v is Dictionary):
				return false
			for k: Variant in v:
				if k not in ["basePower", "effect", "boost"]:
					return false
			if v.has("basePower"):
				if not _assign(res, "z_move_power", v["basePower"]):
					return false
			if v.has("effect"):
				res.z_move_effect = String(v["effect"])
			if v.has("boost"):
				if not _assign(res, "z_move_boosts", v["boost"]):
					return false
			res.has_z_move_data = true
			return true
		"maxMove":
			if not (v is Dictionary) or v.size() != 1 or not v.has("basePower"):
				return false
			return _assign(res, "max_move_power", v["basePower"])
		"naturalGift":
			if not (v is Dictionary) or v.size() != 2 or not v.has("basePower") or not v.has("type"):
				return false
			res.natural_gift_power = int(v["basePower"])
			res.natural_gift_type = String(v["type"])
			return true
		"itemZMove":
			if v is String:
				res.z_move = v
				res.is_z_crystal = true
				return true
			if v is bool and v:
				res.is_z_crystal = true
				return true
			return false
	if kind.begins_with("boolString:"):
		var prop: String = kind.substr(11)
		if v is bool and v:
			res.set(prop, "true")
			return true
		if v is String and v != "true" and not v.is_empty():
			res.set(prop, v)
			return true
		return false
	return false


static func _secondary_in(s: Dictionary, _events: Dictionary) -> BattleSecondary:
	var sec: BattleSecondary = BattleSecondary.new()
	for k: Variant in s:
		var v: Variant = s[k]
		var ok: bool = true
		match k:
			"chance": ok = _assign(sec, "chance", v)
			"status": ok = _assign(sec, "status", v)
			"volatileStatus": ok = _assign(sec, "volatile_status", v)
			"boosts": ok = _assign(sec, "boosts", v)
			"sideCondition": ok = _assign(sec, "side_condition", v)
			"pseudoWeather": ok = _assign(sec, "pseudo_weather", v)
			"self":
				ok = v is Dictionary and v.size() == 1 and v.has("boosts") and _assign(sec, "self_boosts", v["boosts"])
			_: ok = false
		if not ok:
			sec.extra[k] = v
	return sec


static func to_showdown(table: String, res: BattleDexEntry) -> Dictionary:
	var out: Dictionary = {}
	var defaults: Variant = _defaults_of(res)
	var present: Array = Array(res.raw_keys) if not res.raw_keys.is_empty() else REQUIRED.get(table, [])
	for key: Variant in BASE_FIELDS:
		if table == "species" and key == "isNonstandard":
			continue
		_emit(out, key, res.get(BASE_FIELDS[key]), defaults.get(BASE_FIELDS[key]), present.has(key))
	var fields: Dictionary = FIELDS[table]
	for key: Variant in fields:
		var spec: String = fields[key]
		if spec.begins_with("@"):
			_special_out(table, spec.substr(1), key, res, out)
			if out.has(key) and not present.has(key) and _is_empty_value(out[key]):
				out.erase(key)
		else:
			_emit(out, key, res.get(spec), defaults.get(spec), present.has(key))
	if res is BattleEventEffect:
		for k: Variant in res.event_priorities:
			out[String(k)] = res.event_priorities[k]
		for k: Variant in res.event_constants:
			out[String(k)] = res.event_constants[k]
	for k: Variant in res.extra:
		out[k] = _deep(res.extra[k])
	for path: Variant in res.key_order:
		_apply_order(out, String(path).split("."), res.key_order[path])
	if not res.raw_keys.is_empty():
		var sorted: Dictionary = {}
		for k: Variant in res.raw_keys:
			if out.has(k):
				sorted[k] = out[k]
		for k: Variant in out:
			if not sorted.has(k):
				sorted[k] = out[k]
		out = sorted
	return out


static func _record_order(store: Dictionary, path: String, v: Variant) -> void:
	if v is Dictionary:
		if v.size() > 1:
			store[path] = PackedStringArray(v.keys())
		for k: Variant in v:
			_record_order(store, path + "." + str(k), v[k])
	elif v is Array:
		for i: int in v.size():
			_record_order(store, path + "." + str(i), v[i])


static func _apply_order(out: Variant, path: PackedStringArray, order: PackedStringArray) -> void:
	var node: Variant = out
	var parent: Variant = null
	var last: Variant = null
	for p: Variant in path:
		parent = node
		if node is Dictionary and node.has(p):
			last = p
			node = node[p]
		elif node is Array and p.is_valid_int() and int(p) < node.size():
			last = int(p)
			node = node[int(p)]
		else:
			return
	if not (node is Dictionary):
		return
	var sorted: Dictionary = {}
	for k: Variant in order:
		if node.has(k):
			sorted[k] = node[k]
	for k: Variant in node:
		if not sorted.has(k):
			sorted[k] = node[k]
	parent[last] = sorted


static func _defaults_of(res: Object) -> Dictionary:
	var script: Script = res.get_script()
	var base: Script = script
	while base != null and not SCRIPTS.values().has(base.resource_path) and base.get_base_script() != null and base.resource_path.contains("/dex/"):
		base = base.get_base_script()
	var path: String = base.resource_path if base != null else ""
	if not _defaults.has(path):
		var fresh: Object = base.new() if base != null else null
		var d: Dictionary = {}
		if fresh != null:
			for p: Dictionary in fresh.get_property_list():
				if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					d[p["name"]] = fresh.get(p["name"])
		_defaults[path] = d
	return _defaults[path]


static func _is_empty_value(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return true
		TYPE_BOOL:
			return not v
		TYPE_INT, TYPE_FLOAT:
			return v == 0
		TYPE_STRING:
			return v.is_empty()
		TYPE_ARRAY, TYPE_DICTIONARY:
			return v.is_empty()
	return false


static func _is_default(v: Variant, d: Variant) -> bool:
	if v == null:
		return true
	if typeof(v) != typeof(d):
		return false
	return v == d


static func _emit(out: Dictionary, key: String, v: Variant, d: Variant, always: bool = false) -> void:
	if v == null or (not always and _is_default(v, d)):
		return
	out[key] = _plain(v)


static func _plain(v: Variant) -> Variant:
	match typeof(v):
		TYPE_PACKED_STRING_ARRAY:
			return Array(v)
		TYPE_PACKED_INT32_ARRAY:
			return Array(v)
		TYPE_STRING_NAME:
			return String(v)
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k: Variant in v:
				d[String(k)] = _plain(v[k])
			return d
		TYPE_ARRAY:
			return v.map(func(x: Variant) -> Variant: return _plain(x))
		TYPE_OBJECT:
			if v is BattleDexEntry:
				return v.name
	return v


static func _deep(v: Variant) -> Variant:
	return v.duplicate(true) if (v is Dictionary or v is Array) else v


static func _special_out(table: String, kind: String, key: String, res: Object, out: Dictionary) -> void:
	match kind:
		"flags":
			if not res.flags.is_empty() or table == "moves" or table == "abilities":
				var f: Dictionary = {}
				for fl: String in res.flags:
					f[fl] = 1
				out[key] = f
		"type":
			if res.type != null:
				out[key] = res.type.name
		"types":
			out[key] = res.get_type_names()
		"abilities":
			var ab: Dictionary = {}
			for slot: Variant in res.abilities:
				if res.abilities[slot] != null:
					ab[slot] = res.abilities[slot].name
			out[key] = ab
		"accuracy":
			out[key] = true if res.always_hits else res.accuracy
		"secondary":
			if res.single_secondary and res.secondaries.size() == 1:
				out[key] = _secondary_out(res.secondaries[0])
		"secondaries":
			if not res.single_secondary and not res.secondaries.is_empty():
				out[key] = res.secondaries.map(func(s: BattleSecondary) -> Dictionary: return _secondary_out(s))
		"self":
			if res.self_effect != null:
				out[key] = _secondary_out(res.self_effect)
		"selfBoost":
			if not res.self_boost.is_empty():
				out[key] = {"boosts": _plain(res.self_boost)}
		"multihit":
			if res.multihit.size() == 1:
				out[key] = res.multihit[0]
			elif res.multihit.size() > 1:
				out[key] = Array(res.multihit)
		"condition":
			if res.condition != null:
				out[key] = to_showdown("conditions", res.condition)
		"isZ":
			if res.is_z:
				out[key] = res.z_crystal if not res.z_crystal.is_empty() else true
		"isMax":
			if res.is_max:
				out[key] = res.max_pokemon if not res.max_pokemon.is_empty() else true
		"zMove":
			if res.has_z_move_data:
				var z: Dictionary = {}
				if res.z_move_power != 0:
					z["basePower"] = res.z_move_power
				if not res.z_move_effect.is_empty():
					z["effect"] = res.z_move_effect
				if not res.z_move_boosts.is_empty():
					z["boost"] = _plain(res.z_move_boosts)
				out[key] = z
		"maxMove":
			if res.max_move_power != 0:
				out[key] = {"basePower": res.max_move_power}
		"naturalGift":
			if res.natural_gift_power != 0 or not res.natural_gift_type.is_empty():
				out[key] = {"basePower": res.natural_gift_power, "type": res.natural_gift_type}
		"itemZMove":
			if res.is_z_crystal:
				out[key] = res.z_move if not res.z_move.is_empty() else true
	if kind.begins_with("boolString:"):
		var v: String = res.get(kind.substr(11))
		if v == "true":
			out[key] = true
		elif not v.is_empty():
			out[key] = v


static func _secondary_out(s: BattleSecondary) -> Dictionary:
	var d: Dictionary = {}
	if s.chance != 0:
		d["chance"] = s.chance
	if not s.status.is_empty():
		d["status"] = s.status
	if not s.volatile_status.is_empty():
		d["volatileStatus"] = s.volatile_status
	if not s.boosts.is_empty():
		d["boosts"] = _plain(s.boosts)
	if not s.self_boosts.is_empty():
		d["self"] = {"boosts": _plain(s.self_boosts)}
	if not s.side_condition.is_empty():
		d["sideCondition"] = s.side_condition
	if not s.pseudo_weather.is_empty():
		d["pseudoWeather"] = s.pseudo_weather
	for k: Variant in s.extra:
		d[k] = _deep(s.extra[k])
	return d


static func formats_data_out(res: BattleSpecies) -> Dictionary:
	var d: Dictionary = {}
	for k: String in FORMATS_DATA_FIELDS:
		var v: String = res.get(FORMATS_DATA_FIELDS[k])
		if not v.is_empty():
			d[k] = v
	if not res.is_nonstandard.is_empty():
		d["isNonstandard"] = res.is_nonstandard
	return d
