class_name PSDataMove
extends PSBasicEffect
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var type: Variant = null
var target: Variant = null
var basePower: Variant = null
var accuracy: Variant = null
var critRatio: Variant = null
var willCrit: Variant = null
var ohko: Variant = null
var baseMoveType: Variant = null
var secondary: Variant = null
var secondaries: Variant = null
var hasSheerForceBoost: Variant = null
var priority: Variant = null
var category: Variant = null
var overrideOffensivePokemon: Variant = null
var overrideOffensiveStat: Variant = null
var overrideDefensivePokemon: Variant = null
var overrideDefensiveStat: Variant = null
var ignoreNegativeOffensive: Variant = null
var ignorePositiveDefensive: Variant = null
var ignoreOffensive: Variant = null
var ignoreDefensive: Variant = null
var ignoreImmunity: Variant = null
var pp: Variant = null
var noPPBoosts: Variant = null
var status: Variant = null
var weather: Variant = null
var multihit: Variant = null
var isZ: Variant = null
var zMove: Variant = null
var isMax: Variant = null
var maxMove: Variant = null
var flags: Variant = null
var selfSwitch: Variant = null
var ignoreAbility: Variant = null
var damage: Variant = null
var spreadHit: Variant = null
var spreadModifier: Variant = null
var critModifier: Variant = null
var forceSTAB: Variant = null
var volatileStatus: Variant = null
const _CTOR_FIELDS_PSDataMove: Dictionary = {"accuracy": true, "baseMoveType": true, "basePower": true, "category": true, "critRatio": true, "damage": true, "effectType": true, "flags": true, "forceSTAB": true, "fullname": true, "hasSheerForceBoost": true, "ignoreAbility": true, "ignoreDefensive": true, "ignoreImmunity": true, "ignoreNegativeOffensive": true, "ignoreOffensive": true, "ignorePositiveDefensive": true, "isMax": true, "isZ": true, "noPPBoosts": true, "overrideDefensivePokemon": true, "overrideDefensiveStat": true, "overrideOffensivePokemon": true, "overrideOffensiveStat": true, "pp": true, "priority": true, "secondaries": true, "secondary": true, "selfSwitch": true, "spreadHit": true, "status": true, "target": true, "type": true, "volatileStatus": true, "weather": true}

func _init(data: Variant = null) -> void:
	if PSObject._skip_init:
		return
	super(data)
	if JS.truthy(JS.getp(data, "placeholderFor")):
		JS.setp(self, "id", PSDexDataMod.toID(JS.getp(data, "placeholderFor")))
	JS.setp(self, "fullname", ("move: " + JS.getp(self, "name")))
	JS.setp(self, "effectType", "Move")
	JS.setp(self, "type", PSUtils.getString(JS.getp(data, "type")))
	JS.setp(self, "target", JS.getp(data, "target"))
	JS.setp(self, "basePower", JS.to_num(JS.getp(data, "basePower")))
	JS.setp(self, "accuracy", JS.getp(data, "accuracy"))
	var _t1: Variant = JS.to_num(JS.getp(data, "critRatio"))
	JS.setp(self, "critRatio", (_t1 if JS.truthy(_t1) else 1))
	var _t2: Variant = PSUtils.getString(JS.getp(data, "baseMoveType"))
	JS.setp(self, "baseMoveType", (_t2 if (_t2) else JS.getp(self, "type")))
	JS.setp(self, "secondary", (JS.getp(data, "secondary") if JS.truthy(JS.getp(data, "secondary")) else null))
	var _t3: Variant = (JS.getp(data, "secondaries") if JS.truthy(JS.getp(data, "secondaries")) else (([JS.getp(self, "secondary")] if JS.truthy(JS.getp(self, "secondary")) else JS.getp(self, "secondary"))))
	JS.setp(self, "secondaries", (_t3 if JS.truthy(_t3) else null))
	JS.setp(self, "hasSheerForceBoost", (JS.getp(data, "hasSheerForceBoost") if JS.truthy(JS.getp(data, "hasSheerForceBoost")) else false))
	var _t4: Variant = JS.to_num(JS.getp(data, "priority"))
	JS.setp(self, "priority", (_t4 if JS.truthy(_t4) else 0))
	JS.setp(self, "category", JS.getp(data, "category"))
	JS.setp(self, "overrideOffensiveStat", (JS.getp(data, "overrideOffensiveStat") if JS.truthy(JS.getp(data, "overrideOffensiveStat")) else null))
	JS.setp(self, "overrideOffensivePokemon", (JS.getp(data, "overrideOffensivePokemon") if JS.truthy(JS.getp(data, "overrideOffensivePokemon")) else null))
	JS.setp(self, "overrideDefensiveStat", (JS.getp(data, "overrideDefensiveStat") if JS.truthy(JS.getp(data, "overrideDefensiveStat")) else null))
	JS.setp(self, "overrideDefensivePokemon", (JS.getp(data, "overrideDefensivePokemon") if JS.truthy(JS.getp(data, "overrideDefensivePokemon")) else null))
	JS.setp(self, "ignoreNegativeOffensive", (not not (JS.truthy(JS.getp(data, "ignoreNegativeOffensive")))))
	JS.setp(self, "ignorePositiveDefensive", (not not (JS.truthy(JS.getp(data, "ignorePositiveDefensive")))))
	JS.setp(self, "ignoreOffensive", (not not (JS.truthy(JS.getp(data, "ignoreOffensive")))))
	JS.setp(self, "ignoreDefensive", (not not (JS.truthy(JS.getp(data, "ignoreDefensive")))))
	JS.setp(self, "ignoreImmunity", ((JS.getp(data, "ignoreImmunity") if (not (JS.getp(data, "ignoreImmunity") == null)) else (JS.getp(self, "category") == "Status"))))
	JS.setp(self, "pp", JS.to_num(JS.getp(data, "pp")))
	JS.setp(self, "noPPBoosts", (not not (JS.truthy((JS.getp(data, "isZ") if JS.nullish(JS.getp(data, "noPPBoosts")) else JS.getp(data, "noPPBoosts"))))))
	JS.setp(self, "status", (JS.getp(data, "status") if JS.truthy(JS.getp(data, "status")) else null))
	JS.setp(self, "weather", (JS.getp(data, "weather") if JS.truthy(JS.getp(data, "weather")) else null))
	JS.setp(self, "isZ", (JS.getp(data, "isZ") if JS.truthy(JS.getp(data, "isZ")) else false))
	JS.setp(self, "isMax", (JS.getp(data, "isMax") if JS.truthy(JS.getp(data, "isMax")) else false))
	JS.setp(self, "flags", (JS.getp(data, "flags") if JS.truthy(JS.getp(data, "flags")) else {}))
	var _t5: Variant = (((JS.getp(data, "selfSwitch")) if (JS.type_of(JS.getp(data, "selfSwitch")) == "string") else JS.getp(data, "selfSwitch")))
	JS.setp(self, "selfSwitch", (_t5 if JS.truthy(_t5) else null))
	JS.setp(self, "ignoreAbility", (JS.getp(data, "ignoreAbility") if JS.truthy(JS.getp(data, "ignoreAbility")) else false))
	JS.setp(self, "damage", JS.getp(data, "damage"))
	JS.setp(self, "spreadHit", (JS.getp(data, "spreadHit") if JS.truthy(JS.getp(data, "spreadHit")) else false))
	JS.setp(self, "forceSTAB", (not not (JS.truthy(JS.getp(data, "forceSTAB")))))
	JS.setp(self, "volatileStatus", ((JS.getp(data, "volatileStatus")) if (JS.type_of(JS.getp(data, "volatileStatus")) == "string") else null))
	if (((((not (JS.getp(self, "category") == "Status"))) and (not (JS.truthy(JS.getp(data, "maxMove")))))) and ((not JS.seq(JS.getp(self, "id"), "struggle")))):
		JS.setp(self, "maxMove", {"basePower": 1})
		if ((JS.getp(self, "isMax")) or (JS.getp(self, "isZ"))):
			pass
		elif not (JS.truthy(JS.getp(self, "basePower"))):
			JS.setp(JS.getp(self, "maxMove"), "basePower", 100)
		elif JS.includes(["Fighting", "Poison"], JS.getp(self, "type")):
			if (JS.to_num(JS.getp(self, "basePower")) >= 150):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 100)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 110):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 95)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 75):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 90)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 65):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 85)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 55):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 80)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 45):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 75)
			else:
				JS.setp(JS.getp(self, "maxMove"), "basePower", 70)
		else:
			if (JS.to_num(JS.getp(self, "basePower")) >= 150):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 150)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 110):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 140)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 75):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 130)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 65):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 120)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 55):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 110)
			elif (JS.to_num(JS.getp(self, "basePower")) >= 45):
				JS.setp(JS.getp(self, "maxMove"), "basePower", 100)
			else:
				JS.setp(JS.getp(self, "maxMove"), "basePower", 90)
	if (((((((((not (JS.getp(self, "category") == "Status"))) and (not (JS.truthy(JS.getp(data, "zMove")))))) and (not (JS.getp(self, "isZ"))))) and (not (JS.getp(self, "isMax"))))) and ((not JS.seq(JS.getp(self, "id"), "struggle")))):
		var basePower: Variant = JS.getp(self, "basePower")
		JS.setp(self, "zMove", {})
		if (JS.getp(data, "multihit") is Array):
			basePower = basePower * 3
		if not (JS.truthy(basePower)):
			JS.setp(JS.getp(self, "zMove"), "basePower", 100)
		elif (basePower >= 140):
			JS.setp(JS.getp(self, "zMove"), "basePower", 200)
		elif (basePower >= 130):
			JS.setp(JS.getp(self, "zMove"), "basePower", 195)
		elif (basePower >= 120):
			JS.setp(JS.getp(self, "zMove"), "basePower", 190)
		elif (basePower >= 110):
			JS.setp(JS.getp(self, "zMove"), "basePower", 185)
		elif (basePower >= 100):
			JS.setp(JS.getp(self, "zMove"), "basePower", 180)
		elif (basePower >= 90):
			JS.setp(JS.getp(self, "zMove"), "basePower", 175)
		elif (basePower >= 80):
			JS.setp(JS.getp(self, "zMove"), "basePower", 160)
		elif (basePower >= 70):
			JS.setp(JS.getp(self, "zMove"), "basePower", 140)
		elif (basePower >= 60):
			JS.setp(JS.getp(self, "zMove"), "basePower", 120)
		else:
			JS.setp(JS.getp(self, "zMove"), "basePower", 100)
	if not (JS.truthy(JS.getp(self, "gen"))):
		if (((JS.to_num(JS.getp(self, "num")) >= 827)) and (not (JS.getp(self, "isMax")))):
			JS.setp(self, "gen", 9)
		elif (JS.to_num(JS.getp(self, "num")) >= 743):
			JS.setp(self, "gen", 8)
		elif (JS.to_num(JS.getp(self, "num")) >= 622):
			JS.setp(self, "gen", 7)
		elif (JS.to_num(JS.getp(self, "num")) >= 560):
			JS.setp(self, "gen", 6)
		elif (JS.to_num(JS.getp(self, "num")) >= 468):
			JS.setp(self, "gen", 5)
		elif (JS.to_num(JS.getp(self, "num")) >= 355):
			JS.setp(self, "gen", 4)
		elif (JS.to_num(JS.getp(self, "num")) >= 252):
			JS.setp(self, "gen", 3)
		elif (JS.to_num(JS.getp(self, "num")) >= 166):
			JS.setp(self, "gen", 2)
		elif (JS.to_num(JS.getp(self, "num")) >= 1):
			JS.setp(self, "gen", 1)
	PSDexDataMod.assignMissingFields(self, data)
