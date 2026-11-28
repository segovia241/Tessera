class_name PSItem
extends PSBasicEffect
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var fling: Variant = null
var onDrive: Variant = null
var onMemory: Variant = null
var megaStone: Variant = null
var zMove: Variant = null
var zMoveType: Variant = null
var zMoveFrom: Variant = null
var itemUser: Variant = null
var isBerry: Variant = null
var ignoreKlutz: Variant = null
var onPlate: Variant = null
var isGem: Variant = null
var isPokeball: Variant = null
var isPrimalOrb: Variant = null
var condition: Variant = null
var forcedForme: Variant = null
var isChoice: Variant = null
var naturalGift: Variant = null
var spritenum: Variant = null
var boosts: Variant = null
var onEat: Variant = null
var onUse: Variant = null
var onStart: Variant = null
var onEnd: Variant = null
const _CTOR_FIELDS_PSItem: Dictionary = {"effectType": true, "fling": true, "fullname": true, "ignoreKlutz": true, "isBerry": true, "isGem": true, "isPokeball": true, "isPrimalOrb": true, "itemUser": true, "megaStone": true, "onDrive": true, "onMemory": true, "onPlate": true, "zMove": true, "zMoveFrom": true, "zMoveType": true}

func _init(data: Variant = null) -> void:
	if PSObject._skip_init:
		return
	super(data)
	JS.setp(self, "fullname", ("item: " + JS.getp(self, "name")))
	JS.setp(self, "effectType", "Item")
	JS.setp(self, "fling", (JS.getp(data, "fling") if JS.truthy(JS.getp(data, "fling")) else null))
	JS.setp(self, "onDrive", (JS.getp(data, "onDrive") if JS.truthy(JS.getp(data, "onDrive")) else null))
	JS.setp(self, "onMemory", (JS.getp(data, "onMemory") if JS.truthy(JS.getp(data, "onMemory")) else null))
	JS.setp(self, "megaStone", (JS.getp(data, "megaStone") if JS.truthy(JS.getp(data, "megaStone")) else null))
	JS.setp(self, "zMove", (JS.getp(data, "zMove") if JS.truthy(JS.getp(data, "zMove")) else null))
	JS.setp(self, "zMoveType", (JS.getp(data, "zMoveType") if JS.truthy(JS.getp(data, "zMoveType")) else null))
	JS.setp(self, "zMoveFrom", (JS.getp(data, "zMoveFrom") if JS.truthy(JS.getp(data, "zMoveFrom")) else null))
	JS.setp(self, "itemUser", (JS.getp(data, "itemUser") if JS.truthy(JS.getp(data, "itemUser")) else null))
	JS.setp(self, "isBerry", (not not (JS.truthy(JS.getp(data, "isBerry")))))
	JS.setp(self, "ignoreKlutz", (not not (JS.truthy(JS.getp(data, "ignoreKlutz")))))
	JS.setp(self, "onPlate", (JS.getp(data, "onPlate") if JS.truthy(JS.getp(data, "onPlate")) else null))
	JS.setp(self, "isGem", (not not (JS.truthy(JS.getp(data, "isGem")))))
	JS.setp(self, "isPokeball", (not not (JS.truthy(JS.getp(data, "isPokeball")))))
	JS.setp(self, "isPrimalOrb", (not not (JS.truthy(JS.getp(data, "isPrimalOrb")))))
	if not (JS.truthy(JS.getp(self, "gen"))):
		if (JS.to_num(JS.getp(self, "num")) >= 1124):
			JS.setp(self, "gen", 9)
		elif (JS.to_num(JS.getp(self, "num")) >= 927):
			JS.setp(self, "gen", 8)
		elif (JS.to_num(JS.getp(self, "num")) >= 689):
			JS.setp(self, "gen", 7)
		elif (JS.to_num(JS.getp(self, "num")) >= 577):
			JS.setp(self, "gen", 6)
		elif (JS.to_num(JS.getp(self, "num")) >= 537):
			JS.setp(self, "gen", 5)
		elif (JS.to_num(JS.getp(self, "num")) >= 377):
			JS.setp(self, "gen", 4)
		else:
			JS.setp(self, "gen", 3)
	if JS.getp(self, "isBerry"):
		JS.setp(self, "fling", {"basePower": 10})
	if ((JS.getp(self, "onPlate")) and (JS.call_method(JS.getp(self, "id"), "endsWith", ["plate"]))):
		JS.setp(self, "fling", {"basePower": 90})
	if JS.getp(self, "onDrive"):
		JS.setp(self, "fling", {"basePower": 70})
	if JS.truthy(JS.getp(self, "megaStone")):
		JS.setp(self, "fling", {"basePower": 80})
	if JS.getp(self, "onMemory"):
		JS.setp(self, "fling", {"basePower": 50})
	PSDexDataMod.assignMissingFields(self, data)
