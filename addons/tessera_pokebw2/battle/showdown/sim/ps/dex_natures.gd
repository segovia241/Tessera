class_name PSDexNatures
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var dex: Variant = null
var natureCache: Variant = null
var allCache: Variant = null
const _CTOR_FIELDS_PSDexNatures: Dictionary = {"allCache": true, "dex": true, "natureCache": true}

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.natureCache = JSMap.new()
	self.allCache = JS.NULL
	self.dex = dex

func get_(name_: Variant = null) -> Variant:
	if ((name_) and ((not (JS.type_of(name_) == "string")))):
		return name_
	return self.getByID(PSDexDataMod.toID(name_))

func getByID(id: Variant = null) -> Variant:
	if ((JS.seq(id, "")) or (JS.seq(id, "constructor"))):
		return PSDexDataMod.EMPTY_NATURE
	var nature: Variant = self.natureCache.get_(id)
	if nature:
		return nature
	var alias: Variant = self.dex.getAlias(id)
	if JS.truthy(alias):
		nature = self.get_(alias)
		if JS.getp(nature, "exists"):
			self.natureCache.set_(id, nature)
		return nature
	if ((JS.truthy(id)) and (JS.call_method(JS.getp(self.dex.data, "Natures"), "hasOwnProperty", [id]))):
		var natureData: Variant = JS.getp(JS.getp(self.dex.data, "Natures"), id)
		nature = PSNature.new(natureData)
		if (JS.to_num(JS.getp(nature, "gen")) > JS.to_num(self.dex.gen)):
			JS.setp(nature, "isNonstandard", "Future")
	else:
		nature = PSNature.new({"name": id, "exists": false})
	if JS.getp(nature, "exists"):
		self.natureCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [nature]))
	return nature

func all() -> Variant:
	if JS.truthy(self.allCache):
		return self.allCache
	var natures: Variant = []
	for _k1: Variant in JS.keys(JS.getp(self.dex.data, "Natures")):
		var id: Variant = _k1
		natures.append(self.getByID(id))
	self.allCache = natures
	return self.allCache
