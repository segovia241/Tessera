class_name PSAbility
extends PSBasicEffect
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var rating: Variant = null
var suppressWeather: Variant = null
var flags: Variant = null
var condition: Variant = null
const _CTOR_FIELDS_PSAbility: Dictionary = {"effectType": true, "flags": true, "fullname": true, "rating": true, "suppressWeather": true}

func _init(data: Variant = null) -> void:
	if PSObject._skip_init:
		return
	super(data)
	JS.setp(self, "fullname", ("ability: " + JS.getp(self, "name")))
	JS.setp(self, "effectType", "Ability")
	JS.setp(self, "suppressWeather", (not not (JS.truthy(JS.getp(data, "suppressWeather")))))
	JS.setp(self, "flags", (JS.getp(data, "flags") if JS.truthy(JS.getp(data, "flags")) else {}))
	JS.setp(self, "rating", (JS.getp(data, "rating") if JS.truthy(JS.getp(data, "rating")) else 0))
	if not (JS.truthy(JS.getp(self, "gen"))):
		if (JS.to_num(JS.getp(self, "num")) >= 268):
			JS.setp(self, "gen", 9)
		elif (JS.to_num(JS.getp(self, "num")) >= 234):
			JS.setp(self, "gen", 8)
		elif (JS.to_num(JS.getp(self, "num")) >= 192):
			JS.setp(self, "gen", 7)
		elif (JS.to_num(JS.getp(self, "num")) >= 165):
			JS.setp(self, "gen", 6)
		elif (JS.to_num(JS.getp(self, "num")) >= 124):
			JS.setp(self, "gen", 5)
		elif (JS.to_num(JS.getp(self, "num")) >= 77):
			JS.setp(self, "gen", 4)
		elif (JS.to_num(JS.getp(self, "num")) >= 1):
			JS.setp(self, "gen", 3)
	PSDexDataMod.assignMissingFields(self, data)
