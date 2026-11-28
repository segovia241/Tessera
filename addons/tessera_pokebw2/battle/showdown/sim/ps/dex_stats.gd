class_name PSDexStats
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var shortNames: Variant = null
var mediumNames: Variant = null
var names: Variant = null

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	if (not JS.seq(dex.gen, 1)):
		self.shortNames = {"__proto__": JS.NULL, "hp": "HP", "atk": "Atk", "def": "Def", "spa": "SpA", "spd": "SpD", "spe": "Spe"}
		self.mediumNames = {"__proto__": JS.NULL, "hp": "HP", "atk": "Attack", "def": "Defense", "spa": "Sp. Atk", "spd": "Sp. Def", "spe": "Speed"}
		self.names = {"__proto__": JS.NULL, "hp": "HP", "atk": "Attack", "def": "Defense", "spa": "Special Attack", "spd": "Special Defense", "spe": "Speed"}
	else:
		self.shortNames = {"__proto__": JS.NULL, "hp": "HP", "atk": "Atk", "def": "Def", "spa": "Spc", "spd": "[SpD]", "spe": "Spe"}
		self.mediumNames = {"__proto__": JS.NULL, "hp": "HP", "atk": "Attack", "def": "Defense", "spa": "Special", "spd": "[Sp. Def]", "spe": "Speed"}
		self.names = {"__proto__": JS.NULL, "hp": "HP", "atk": "Attack", "def": "Defense", "spa": "Special", "spd": "[Special Defense]", "spe": "Speed"}

func getID(name_: Variant = null) -> Variant:
	if (name_ == "Spd"):
		return "spe"
	var id: Variant = PSDexDataMod.toID(name_)
	if JS.getp(PSDexDataMod.reverseCache, id):
		return JS.getp(PSDexDataMod.reverseCache, id)
	if JS.includes(PSDexDataMod.idsCache, id):
		return id
	return JS.NULL

func ids() -> Variant:
	return PSDexDataMod.idsCache
