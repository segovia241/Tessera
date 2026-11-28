class_name PSTypeInfo
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var id: Variant = null
var name: Variant = null
var effectType: Variant = null
var exists: Variant = null
var gen: Variant = null
var isNonstandard: Variant = null
var damageTaken: Variant = null
var HPivs: Variant = null
var HPdvs: Variant = null
const _CTOR_FIELDS_PSTypeInfo: Dictionary = {"HPdvs": true, "HPivs": true, "damageTaken": true, "effectType": true, "exists": true, "gen": true, "id": true, "isNonstandard": true, "name": true}

func _init(data: Variant = null) -> void:
	if PSObject._skip_init:
		return
	JS.setp(self, "name", JS.getp(data, "name"))
	JS.setp(self, "id", JS.getp(data, "id"))
	var _t1: Variant = PSUtils.getString(JS.getp(data, "effectType"))
	JS.setp(self, "effectType", (_t1 if (_t1) else "Type"))
	JS.setp(self, "exists", ((not not (JS.truthy(JS.getp(self, "id")))) if JS.nullish(JS.getp(data, "exists")) else JS.getp(data, "exists")))
	JS.setp(self, "gen", (JS.getp(data, "gen") if JS.truthy(JS.getp(data, "gen")) else 0))
	JS.setp(self, "isNonstandard", (JS.getp(data, "isNonstandard") if JS.truthy(JS.getp(data, "isNonstandard")) else JS.NULL))
	JS.setp(self, "damageTaken", (JS.getp(data, "damageTaken") if JS.truthy(JS.getp(data, "damageTaken")) else {}))
	JS.setp(self, "HPivs", (JS.getp(data, "HPivs") if JS.truthy(JS.getp(data, "HPivs")) else {}))
	JS.setp(self, "HPdvs", (JS.getp(data, "HPdvs") if JS.truthy(JS.getp(data, "HPdvs")) else {}))
	PSDexDataMod.assignMissingFields(self, data)

func toString() -> Variant:
	return JS.getp(self, "name")
