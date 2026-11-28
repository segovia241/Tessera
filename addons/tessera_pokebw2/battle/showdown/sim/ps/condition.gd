class_name PSCondition
extends PSBasicEffect
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var counterMax: Variant = null
var effectOrder: Variant = null
var durationCallback: Variant = null
var onCopy: Variant = null
var onEnd: Variant = null
var onRestart: Variant = null
var onStart: Variant = null
var onBattleStart: Variant = null
const _CTOR_FIELDS_PSCondition: Dictionary = {"effectType": true}

func _init(data: Variant = null) -> void:
	if PSObject._skip_init:
		return
	super(data)
	JS.setp(self, "effectType", ((JS.getp(data, "effectType") if JS.includes(["Weather", "Status", "Terrain"], JS.getp(data, "effectType")) else "Condition")))
	PSDexDataMod.assignMissingFields(self, data)
