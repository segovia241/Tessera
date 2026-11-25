class_name PSNature
extends PSBasicEffect

var plus: Variant = null
var minus: Variant = null
const _CTOR_FIELDS_PSNature: Dictionary = {"effectType": true, "fullname": true, "gen": true, "minus": true, "plus": true}

func _init(data: Variant = null) -> void:
	if PSObject._skip_init:
		return
	super(data)
	JS.setp(self, "fullname", ("nature: " + JS.getp(self, "name")))
	JS.setp(self, "effectType", "Nature")
	JS.setp(self, "gen", 3)
	JS.setp(self, "plus", (JS.getp(data, "plus") if JS.truthy(JS.getp(data, "plus")) else null))
	JS.setp(self, "minus", (JS.getp(data, "minus") if JS.truthy(JS.getp(data, "minus")) else null))
	PSDexDataMod.assignMissingFields(self, data)
