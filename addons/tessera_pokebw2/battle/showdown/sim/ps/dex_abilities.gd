class_name PSDexAbilities
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var dex: Variant = null
var abilityCache: Variant = null
var allCache: Variant = null
const _CTOR_FIELDS_PSDexAbilities: Dictionary = {"abilityCache": true, "allCache": true, "dex": true}

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.abilityCache = JSMap.new()
	self.allCache = JS.NULL
	self.dex = dex

func get_(name_: Variant = null) -> Variant:
	if name_ == null:
		name_ = ""
	if ((name_) and ((not (JS.type_of(name_) == "string")))):
		return name_
	var id: Variant = PSDexDataMod.toID(name_.strip_edges())
	return self.getByID(id)

func getByID(id: Variant = null) -> Variant:
	if ((JS.seq(id, "")) or (JS.seq(id, "constructor"))):
		return PSDexAbilitiesMod.EMPTY_ABILITY
	var ability: Variant = self.abilityCache.get_(id)
	if ability:
		return ability
	if JS.truthy(self.dex.getAlias(id)):
		ability = self.get_(self.dex.getAlias(id))
	elif ((JS.truthy(id)) and (JS.call_method(JS.getp(self.dex.data, "Abilities"), "hasOwnProperty", [id]))):
		var abilityData: Variant = JS.getp(JS.getp(self.dex.data, "Abilities"), id)
		ability = PSAbility.new(JS.merge([{"name": id}, abilityData]))
		if (JS.to_num(JS.getp(ability, "gen")) > JS.to_num(self.dex.gen)):
			JS.setp((ability), "isNonstandard", "Future")
		if (((self.dex.currentMod == "gen7letsgo")) and ((not JS.seq(JS.getp(ability, "id"), "noability")))):
			JS.setp((ability), "isNonstandard", "Past")
		if (((((self.dex.currentMod == "gen7letsgo")) or ((JS.to_num(self.dex.gen) <= 2)))) and (JS.seq(JS.getp(ability, "id"), "noability"))):
			JS.setp((ability), "isNonstandard", JS.NULL)
	else:
		ability = PSAbility.new({"id": id, "name": id, "exists": false})
	if JS.getp(ability, "exists"):
		self.abilityCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [ability]))
	return ability

func all() -> Variant:
	if JS.truthy(self.allCache):
		return self.allCache
	var abilities: Variant = []
	for _k1: Variant in JS.keys(JS.getp(self.dex.data, "Abilities")):
		var id: Variant = _k1
		abilities.append(self.getByID(id))
	self.allCache = abilities
	return self.allCache
