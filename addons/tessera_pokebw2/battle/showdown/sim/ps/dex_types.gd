class_name PSDexTypes
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var dex: Variant = null
var typeCache: Variant = null
var allCache: Variant = null
var namesCache: Variant = null
const _CTOR_FIELDS_PSDexTypes: Dictionary = {"allCache": true, "dex": true, "namesCache": true, "typeCache": true}

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.typeCache = JSMap.new()
	self.allCache = JS.NULL
	self.namesCache = JS.NULL
	self.dex = dex

func get_(name_: Variant = null) -> Variant:
	if ((name_) and ((not (JS.type_of(name_) == "string")))):
		return name_
	return self.getByID(PSDexDataMod.toID(name_))

func getByID(id: Variant = null) -> Variant:
	if ((JS.seq(id, "")) or (JS.seq(id, "constructor"))):
		return PSDexDataMod.EMPTY_TYPE_INFO
	var type: Variant = self.typeCache.get_(id)
	if type:
		return type
	var typeName: Variant = (JS.call_method(id, "charAt", [0]).to_upper() + JS.call_method(id, "substr", [1]))
	if ((typeName) and (JS.call_method(JS.getp(self.dex.data, "TypeChart"), "hasOwnProperty", [id]))):
		type = PSTypeInfo.new(JS.merge([{"name": typeName, "id": id}, JS.getp(JS.getp(self.dex.data, "TypeChart"), id)]))
	else:
		type = PSTypeInfo.new({"name": typeName, "id": id, "exists": false, "effectType": "EffectType"})
	if JS.getp(type, "exists"):
		self.typeCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [type]))
	return type

func names() -> Variant:
	if JS.truthy(self.namesCache):
		return self.namesCache
	var _f1: Variant = func(type: Variant = null) -> Variant:
		return (not JS.getp(type, "isNonstandard"))
	var _f2: Variant = func(type_2: Variant = null) -> Variant:
		return JS.getp(type_2, "name")
	self.namesCache = JS.map(JS.filter(self.all(), _f1), _f2)
	return self.namesCache

func isName(name_: Variant = null) -> Variant:
	if not (name_):
		return false
	var id: Variant = name_.to_lower()
	var typeName: Variant = (JS.char_at(id, 0).to_upper() + JS.substr(id, 1))
	return ((JS.seq(name_, typeName)) and (JS.call_method(JS.getp(self.dex.data, "TypeChart"), "hasOwnProperty", [id])))

func all() -> Variant:
	if JS.truthy(self.allCache):
		return self.allCache
	var types: Variant = []
	for _k1: Variant in JS.keys(JS.getp(self.dex.data, "TypeChart")):
		var id: Variant = _k1
		types.append(self.getByID(id))
	self.allCache = types
	return self.allCache
