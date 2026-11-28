class_name PSLearnset
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var effectType: Variant = null
var learnset: Variant = null
var eventOnly: Variant = null
var eventData: Variant = null
var encounters: Variant = null
var exists: Variant = null
var species: Variant = null
const _CTOR_FIELDS_PSLearnset: Dictionary = {"effectType": true, "encounters": true, "eventData": true, "eventOnly": true, "exists": true, "learnset": true, "species": true}

func _init(data: Variant = null, species: Variant = null) -> void:
	if PSObject._skip_init:
		return
	JS.setp(self, "exists", true)
	JS.setp(self, "effectType", "Learnset")
	JS.setp(self, "learnset", (JS.getp(data, "learnset") if JS.truthy(JS.getp(data, "learnset")) else null))
	JS.setp(self, "eventOnly", (not not (JS.truthy(JS.getp(data, "eventOnly")))))
	JS.setp(self, "eventData", (JS.getp(data, "eventData") if JS.truthy(JS.getp(data, "eventData")) else null))
	JS.setp(self, "encounters", (JS.getp(data, "encounters") if JS.truthy(JS.getp(data, "encounters")) else null))
	JS.setp(self, "species", species)
	var eventData: Variant = PSUtils.deepClone(JS.getp(self, "eventData"))
	var update: Variant = false
	if JS.truthy(eventData):
		var _it1: Variant = JS.iter(eventData)
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var eventInfo: Variant = _it1[_i2]
			_i2 += 1
			if JS.seq(JS.getp(eventInfo, "source"), "gen8legends"):
				JS.setp(eventInfo, "pokeball", "strangeball")
				update = true
	if update:
		JS.setp(self, "eventData", PSUtils.deepFreeze(eventData))
