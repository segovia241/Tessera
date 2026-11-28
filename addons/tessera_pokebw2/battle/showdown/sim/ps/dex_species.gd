class_name PSDexSpecies
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var dex: Variant = null
var speciesCache: Variant = null
var learnsetCache: Variant = null
var allCache: Variant = null
const _CTOR_FIELDS_PSDexSpecies: Dictionary = {"allCache": true, "dex": true, "learnsetCache": true, "speciesCache": true}

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.speciesCache = JSMap.new()
	self.learnsetCache = JSMap.new()
	self.allCache = JS.NULL
	self.dex = dex

func get_(name_: Variant = null) -> Variant:
	if ((name_) and ((not (JS.type_of(name_) == "string")))):
		return name_
	var id: Variant = ""
	if name_:
		name_ = name_.strip_edges()
		id = PSDexDataMod.toID(name_)
		if ((JS.seq(id, "nidoran")) and (name_.ends_with("♀"))):
			id = "nidoranf"
		elif ((JS.seq(id, "nidoran")) and (name_.ends_with("♂"))):
			id = "nidoranm"
	return self.getByID(id)

func getByID(id: Variant = null) -> Variant:
	if ((JS.seq(id, "")) or (JS.seq(id, "constructor"))):
		return PSDexSpeciesMod.EMPTY_SPECIES
	var species: Variant = [self.speciesCache.get_(id)]
	if JS.truthy(species[0]):
		return species[0]
	var alias: Variant = self.dex.getAlias(id)
	if JS.truthy(alias):
		if JS.call_method(JS.getp(self.dex.data, "FormatsData"), "hasOwnProperty", [id]):
			species[0] = PSSpecies.new(JS.merge([JS.getp(JS.getp(self.dex.data, "Pokedex"), alias), JS.getp(JS.getp(self.dex.data, "FormatsData"), id), {"name": id}]))
			JS.setp(species[0], "abilities", {"0": JS.getp(JS.getp(species[0], "abilities"), "S")})
		else:
			species[0] = self.get_(alias)
			if (null if JS.nullish(JS.getp(self.dex.data, "Pokedex")) else (null if JS.nullish(JS.getp(JS.getp(self.dex.data, "Pokedex"), id)) else JS.getp(JS.getp(JS.getp(self.dex.data, "Pokedex"), id), "isCosmeticForme"))):
				var cosmeticForme: Variant = JS.getp(JS.getp(self.dex.data, "Pokedex"), id)
				species[0] = PSSpecies.new(JS.merge([species[0], cosmeticForme, {"name": ((JS.getp(species[0], "baseSpecies") + "-") + JS.getp(cosmeticForme, "forme")), "baseForme": "", "otherFormes": JS.NULL, "cosmeticFormes": JS.NULL}]))
			if JS.truthy(JS.getp(species[0], "cosmeticFormes")):
				var _it1: Variant = JS.getp(species[0], "cosmeticFormes")
				var _i2: Variant = 0
				while _i2 < _it1.size():
					var forme: Variant = _it1[_i2]
					_i2 += 1
					if JS.call_method(JS.getp(self.dex.data, "Pokedex"), "hasOwnProperty", [PSDexDataMod.toID(forme)]):
						continue
					if JS.seq(PSDexDataMod.toID(forme), id):
						species[0] = PSSpecies.new(JS.merge([species[0], {"name": forme, "forme": JS.str_slice(forme, (JS.getp(species[0], "name").length() + 1)), "baseSpecies": JS.getp(species[0], "name"), "baseForme": "", "isCosmeticForme": true, "otherFormes": JS.NULL, "cosmeticFormes": JS.NULL}]))
						break
		self.speciesCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [species[0]]))
		return species[0]
	if not (JS.call_method(JS.getp(self.dex.data, "Pokedex"), "hasOwnProperty", [id])):
		var aliasTo: Variant = ""
		var formeNames: Variant = {"alola": ["a", "alola", "alolan"], "galar": ["g", "galar", "galarian"], "hisui": ["h", "hisui", "hisuian"], "paldea": ["p", "paldea", "paldean"], "mega": ["m", "mega"], "primal": ["p", "primal"]}
		for _k3: Variant in JS.keys(formeNames):
			var forme_2: Variant = _k3
			var pokeName: Variant = ""
			var _it4: Variant = JS.getp(formeNames, forme_2)
			var _i5: Variant = 0
			while _i5 < _it4.size():
				var i: Variant = _it4[_i5]
				_i5 += 1
				if JS.call_method(id, "startsWith", [i]):
					pokeName = JS.call_method(id, "slice", [JS.getp(i, "length")])
				elif JS.call_method(id, "endsWith", [i]):
					pokeName = JS.call_method(id, "slice", [0, (-JS.getp(i, "length"))])
			var _t6: Variant = self.dex.getAlias(pokeName)
			pokeName = (_t6 if JS.truthy(_t6) else pokeName)
			if JS.truthy(JS.getp(JS.getp(self.dex.data, "Pokedex"), (pokeName + forme_2))):
				aliasTo = (pokeName + forme_2)
				break
		if aliasTo:
			species[0] = self.get_(aliasTo)
			if JS.getp(species[0], "exists"):
				self.speciesCache.set_(id, species[0])
				return species[0]
	if ((JS.truthy(id)) and (JS.call_method(JS.getp(self.dex.data, "Pokedex"), "hasOwnProperty", [id]))):
		var pokedexData: Variant = JS.getp(JS.getp(self.dex.data, "Pokedex"), id)
		var baseSpeciesTags: Variant = (JS.getp(JS.getp(JS.getp(self.dex.data, "Pokedex"), PSDexDataMod.toID(JS.getp(pokedexData, "baseSpecies"))), "tags") if (JS.getp(pokedexData, "baseSpecies")) else JS.getp(pokedexData, "baseSpecies"))
		species[0] = PSSpecies.new(JS.merge([{"tags": baseSpeciesTags}, pokedexData, JS.getp(JS.getp(self.dex.data, "FormatsData"), id)]))
		var baseSpeciesStatuses: Variant = JS.getp(JS.getp(self.dex.data, "Conditions"), PSDexDataMod.toID(JS.getp(species[0], "baseSpecies")))
		if (not (baseSpeciesStatuses == null)):
			for _k7: Variant in JS.keys(baseSpeciesStatuses):
				var key: Variant = _k7
				if not (JS.has_key(species[0], key)):
					JS.setp((species[0]), key, JS.getp((baseSpeciesStatuses), key))
		if ((((((not (JS.getp(species[0], "tier"))) and (not (JS.getp(species[0], "doublesTier"))))) and (not (JS.getp(species[0], "natDexTier"))))) and ((not JS.seq(JS.getp(species[0], "baseSpecies"), JS.getp(species[0], "name"))))):
			if (JS.getp(species[0], "baseSpecies") == "Mimikyu"):
				var _t8: Variant = JS.getp(JS.getp(JS.getp(self.dex.data, "FormatsData"), PSDexDataMod.toID(JS.getp(species[0], "baseSpecies"))), "tier")
				JS.setp(species[0], "tier", (_t8 if (_t8) else "Illegal"))
				var _t9: Variant = JS.getp(JS.getp(JS.getp(self.dex.data, "FormatsData"), PSDexDataMod.toID(JS.getp(species[0], "baseSpecies"))), "doublesTier")
				JS.setp(species[0], "doublesTier", (_t9 if (_t9) else JS.getp(species[0], "tier")))
				var _t10: Variant = JS.getp(JS.getp(JS.getp(self.dex.data, "FormatsData"), PSDexDataMod.toID(JS.getp(species[0], "baseSpecies"))), "natDexTier")
				JS.setp(species[0], "natDexTier", (_t10 if (_t10) else JS.getp(species[0], "tier")))
			elif JS.call_method(JS.getp(species[0], "id"), "endsWith", ["totem"]):
				var _t11: Variant = JS.getp(JS.getp(JS.getp(self.dex.data, "FormatsData"), JS.call_method(JS.getp(species[0], "id"), "slice", [0, -5])), "tier")
				JS.setp(species[0], "tier", (_t11 if (_t11) else "Illegal"))
				var _t12: Variant = JS.getp(JS.getp(JS.getp(self.dex.data, "FormatsData"), JS.call_method(JS.getp(species[0], "id"), "slice", [0, -5])), "doublesTier")
				JS.setp(species[0], "doublesTier", (_t12 if (_t12) else JS.getp(species[0], "tier")))
				var _t13: Variant = JS.getp(JS.getp(JS.getp(self.dex.data, "FormatsData"), JS.call_method(JS.getp(species[0], "id"), "slice", [0, -5])), "natDexTier")
				JS.setp(species[0], "natDexTier", (_t13 if (_t13) else JS.getp(species[0], "tier")))
			elif JS.truthy(JS.getp(species[0], "battleOnly")):
				var _t14: Variant = JS.getp(JS.getp(self.dex.data, "FormatsData"), PSDexDataMod.toID(JS.getp(species[0], "battleOnly")))
				var _t15: Variant = (null if JS.nullish(_t14) else JS.getp(_t14, "tier"))
				JS.setp(species[0], "tier", (_t15 if (_t15) else "Illegal"))
				var _t16: Variant = JS.getp(JS.getp(self.dex.data, "FormatsData"), PSDexDataMod.toID(JS.getp(species[0], "battleOnly")))
				var _t17: Variant = (null if JS.nullish(_t16) else JS.getp(_t16, "doublesTier"))
				JS.setp(species[0], "doublesTier", (_t17 if (_t17) else JS.getp(species[0], "tier")))
				var _t18: Variant = JS.getp(JS.getp(self.dex.data, "FormatsData"), PSDexDataMod.toID(JS.getp(species[0], "battleOnly")))
				var _t19: Variant = (null if JS.nullish(_t18) else JS.getp(_t18, "natDexTier"))
				JS.setp(species[0], "natDexTier", (_t19 if (_t19) else JS.getp(species[0], "tier")))
			else:
				var baseFormatsData: Variant = JS.getp(JS.getp(self.dex.data, "FormatsData"), PSDexDataMod.toID(JS.getp(species[0], "baseSpecies")))
				if not (JS.truthy(baseFormatsData)):
					JS.throw_error(JS.error((JS.getp(species[0], "baseSpecies") + " has no formats-data entry"), "Error"))
					return null
				JS.setp(species[0], "tier", (JS.getp(baseFormatsData, "tier") if (JS.getp(baseFormatsData, "tier")) else "Illegal"))
				JS.setp(species[0], "doublesTier", (JS.getp(baseFormatsData, "doublesTier") if (JS.getp(baseFormatsData, "doublesTier")) else JS.getp(species[0], "tier")))
				JS.setp(species[0], "natDexTier", (JS.getp(baseFormatsData, "natDexTier") if (JS.getp(baseFormatsData, "natDexTier")) else JS.getp(species[0], "tier")))
		if not (JS.getp(species[0], "tier")):
			JS.setp(species[0], "tier", "Illegal")
		if not (JS.getp(species[0], "doublesTier")):
			JS.setp(species[0], "doublesTier", JS.getp(species[0], "tier"))
		if not (JS.getp(species[0], "natDexTier")):
			JS.setp(species[0], "natDexTier", JS.getp(species[0], "tier"))
		if (JS.to_num(JS.getp(species[0], "gen")) > JS.to_num(self.dex.gen)):
			JS.setp(species[0], "tier", "Illegal")
			JS.setp(species[0], "doublesTier", "Illegal")
			JS.setp(species[0], "natDexTier", "Illegal")
			JS.setp(species[0], "isNonstandard", "Future")
		if (((self.dex.currentMod == "gen7letsgo")) and (not (JS.getp(species[0], "isNonstandard")))):
			var isLetsGo: Variant = ((((((JS.to_num(JS.getp(species[0], "gen")) <= 7)) and ((((JS.to_num(JS.getp(species[0], "num")) <= 151)) or (JS.includes(["Meltan", "Melmetal"], JS.getp(species[0], "name"))))))) and (((((not (JS.getp(species[0], "forme"))) or (JS.getp(species[0], "isMega")))) or (((JS.includes(["Alola", "Starter"], JS.getp(species[0], "forme"))) and ((not (JS.getp(species[0], "name") == "Pikachu-Alola")))))))))
			if not (isLetsGo):
				JS.setp(species[0], "isNonstandard", "Past")
		if (((self.dex.currentMod == "gen8bdsp")) and (((not (JS.getp(species[0], "isNonstandard"))) or ((JS.getp(species[0], "isNonstandard") == "CAP"))))):
			if (((((JS.to_num(JS.getp(species[0], "gen")) > 4)) or ((((JS.to_num(JS.getp(species[0], "num")) < 1)) and ((not JS.seq(JS.getp(species[0], "isNonstandard"), "CAP"))))))) or (JS.seq(JS.getp(species[0], "id"), "pichuspikyeared"))):
				JS.setp(species[0], "isNonstandard", "Future")
				JS.setp(species[0], "natDexTier", "Illegal")
				JS.setp(species[0], "doublesTier", JS.getp(species[0], "natDexTier"))
				JS.setp(species[0], "tier", JS.getp(species[0], "doublesTier"))
		var _f20: Variant = func(evo: Variant = null) -> Variant:
			var evoSpecies: Variant = self.get_(evo)
			return ((((not (JS.getp(evoSpecies, "isNonstandard"))) or (JS.seq(JS.getp(evoSpecies, "isNonstandard"), (null if JS.nullish(species[0]) else JS.getp(species[0], "isNonstandard")))))) or ((JS.getp(evoSpecies, "isNonstandard") == "Unobtainable")))
		JS.setp(species[0], "nfe", JS.some(JS.getp(species[0], "evos"), _f20))
		JS.setp(species[0], "canHatch", ((JS.getp(species[0], "canHatch")) or (((((not (JS.includes(["Ditto", "Undiscovered"], JS.getp(JS.getp(species[0], "eggGroups"), 0)))) and (not (JS.getp(species[0], "prevo"))))) and ((not (JS.getp(species[0], "name") == "Manaphy")))))))
		if JS.seq(self.dex.gen, 1):
			JS.setp(species[0], "bst", JS.getp(species[0], "bst") - JS.getp(JS.getp(species[0], "baseStats"), "spd"))
		if (JS.to_num(self.dex.gen) < 5):
			JS.setp(species[0], "abilities", JS.call_fn(self.dex.deepClone, self.dex, [JS.getp(species[0], "abilities")]))
			JS.del(JS.getp(species[0], "abilities"), "H")
		if ((JS.seq(self.dex.gen, 3)) and (JS.seq(JS.getp(self.dex.abilities.get_(JS.getp(JS.getp(species[0], "abilities"), "1")), "gen"), 4))):
			JS.del(JS.getp(species[0], "abilities"), "1")
		if self.dex.parentMod:
			var parentMod: Variant = self.dex.mod(self.dex.parentMod)
			if JS.seq(JS.getp(JS.getp(self.dex.data, "Pokedex"), id), JS.getp(JS.getp(parentMod.data, "Pokedex"), id)):
				var parentSpecies: Variant = parentMod.species.getByID(id)
				if ((JS.seq(JS.getp(species[0], "tier"), JS.getp(parentSpecies, "tier"))) and (JS.invoke(JS.deep_equal, [species[0], parentSpecies]))):
					species[0] = parentSpecies
	else:
		species[0] = PSSpecies.new({"id": id, "name": id, "exists": false, "tier": "Illegal", "doublesTier": "Illegal", "natDexTier": "Illegal", "isNonstandard": "Custom"})
	if JS.getp(species[0], "exists"):
		self.speciesCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [species[0]]))
	return species[0]

func getMovePool(id: Variant = null, isNatDex: Variant = null) -> Variant:
	if isNatDex == null:
		isNatDex = false
	var eggMovesOnly: Variant = false
	var maxGen: Variant = [self.dex.gen]
	var gen3HMMoves: Variant = ["cut", "fly", "surf", "strength", "flash", "rocksmash", "waterfall", "dive"]
	var gen4HMMoves: Variant = ["cut", "fly", "surf", "strength", "rocksmash", "waterfall", "rockclimb"]
	var movePool: Variant = JSSet.new()
	var _it1: Variant = self.getFullLearnset(id)
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var species: Variant = JS.getp(_t3, "species")
		var learnset: Variant = JS.getp(_t3, "learnset")
		_i2 += 1
		if not (eggMovesOnly):
			eggMovesOnly = self.eggMovesOnly(species, self.get_(id))
		for _k4: Variant in JS.keys(learnset):
			var moveid: Variant = _k4
			if (not JS.seq(JS.getp(species, "isNonstandard"), "CAP")):
				if ((JS.includes(gen4HMMoves, moveid)) and ((JS.to_num(self.dex.gen) >= 5))):
					var _f5: Variant = func(source: Variant = null) -> Variant:
						return (((JS.parse_int(JS.char_at(source, 0)) >= 5)) and ((JS.parse_int(JS.char_at(source, 0)) <= JS.to_num(self.dex.gen))))
					if not (JS.some(JS.getp(learnset, moveid), _f5)):
						continue
				else:
					var _f6: Variant = func(source_3: Variant = null) -> Variant:
						return (((JS.parse_int(JS.char_at(source_3, 0)) >= 4)) and ((JS.parse_int(JS.char_at(source_3, 0)) <= JS.to_num(self.dex.gen))))
					if ((((JS.includes(gen3HMMoves, moveid)) and ((JS.to_num(self.dex.gen) >= 4)))) and (not (JS.some(JS.getp(learnset, moveid), _f6)))):
						continue
			if eggMovesOnly:
				var _f7: Variant = func(source_4: Variant = null) -> Variant:
					return source_4.begins_with("9E")
				if JS.some(JS.getp(learnset, moveid), _f7):
					movePool.add(moveid)
			elif (maxGen[0] >= 9):
				var _f8: Variant = func(source_5: Variant = null) -> Variant:
					return source_5.begins_with("9")
				if ((isNatDex) or (JS.some(JS.getp(learnset, moveid), _f8))):
					movePool.add(moveid)
			else:
				var _f9: Variant = func(source_6: Variant = null) -> Variant:
					return (JS.parse_int(JS.char_at(source_6, 0)) <= maxGen[0])
				if JS.some(JS.getp(learnset, moveid), _f9):
					movePool.add(moveid)
			if (((moveid == "sketch")) and (movePool.has("sketch"))):
				if JS.seq(JS.getp(species, "isNonstandard"), "CAP"):
					continue
				var _f10: Variant = func(m: Variant = null) -> Variant:
					return ((not (JS.truthy(JS.getp(JS.getp(m, "flags"), "nosketch")))) and (not (JS.getp(m, "isNonstandard"))))
				var sketchables: Variant = JS.filter(self.dex.moves.all(), _f10)
				var _it11: Variant = sketchables
				var _i12: Variant = 0
				while _i12 < _it11.size():
					var move: Variant = _it11[_i12]
					_i12 += 1
					movePool.add(JS.getp(move, "id"))
				break
		if JS.getp(species, "evoRegion"):
			if (JS.to_num(self.dex.gen) >= 9):
				eggMovesOnly = true
			if ((JS.seq(self.dex.gen, 8)) and ((JS.getp(species, "evoRegion") == "Alola"))):
				maxGen[0] = 7
	return movePool

func getFullLearnset(id: Variant = null) -> Variant:
	var originalSpecies: Variant = self.get_(id)
	var species: Variant = originalSpecies
	var out: Variant = []
	var alreadyChecked: Variant = {}
	while (((null if JS.nullish(species) else JS.getp(species, "name"))) and (not (JS.getp(alreadyChecked, JS.getp(species, "id"))))):
		JS.setp(alreadyChecked, JS.getp(species, "id"), true)
		var learnset: Variant = self.getLearnsetData(JS.getp(species, "id"))
		if JS.truthy(JS.getp(learnset, "learnset")):
			out.append(learnset)
			species = self.learnsetParent(species, true)
			continue
		if (not JS.seq(((JS.getp(species, "changesFrom") if (JS.getp(species, "changesFrom")) else JS.getp(species, "baseSpecies"))), JS.getp(species, "name"))):
			species = self.get_((JS.getp(species, "changesFrom") if (JS.getp(species, "changesFrom")) else JS.getp(species, "baseSpecies")))
			continue
		if JS.getp(species, "isNonstandard"):
			return out
		if ((JS.getp(species, "prevo")) and (JS.truthy(JS.getp(self.getLearnsetData(PSDexDataMod.toID(JS.getp(species, "prevo"))), "learnset")))):
			species = self.get_(PSDexDataMod.toID(JS.getp(species, "prevo")))
			continue
		JS.throw_error(JS.error(("Species with no learnset data: " + JS.string(JS.getp(species, "id"))), "Error"))
		return null
	return out

func learnsetParent(species: Variant = null, checkingMoves: Variant = null) -> Variant:
	if checkingMoves == null:
		checkingMoves = false
	if ((not (JS.truthy(JS.getp(self.getLearnsetData(JS.getp(species, "id")), "learnset")))) and (JS.getp(species, "forme"))):
		return self.get_((JS.getp(species, "changesFrom") if (JS.getp(species, "changesFrom")) else JS.getp(species, "baseSpecies")))
	elif JS.getp(species, "prevo"):
		if self.dex.currentMod.begins_with("champions"):
			return JS.NULL
		species = self.get_(JS.getp(species, "prevo"))
		if (JS.to_num(JS.getp(species, "gen")) > JS.max_(2, self.dex.gen)):
			return JS.NULL
		return species
	elif ((JS.getp(species, "changesFrom")) and ((not (JS.getp(species, "baseSpecies") == "Kyurem")))):
		return self.get_(JS.getp(species, "changesFrom"))
	elif ((((((checkingMoves) and (not (JS.getp(species, "prevo"))))) and (JS.getp(species, "baseSpecies")))) and (JS.getp(self.get_(JS.getp(species, "baseSpecies")), "prevo"))):
		var baseEvo: Variant = self.get_(JS.getp(species, "baseSpecies"))
		while JS.getp(baseEvo, "prevo"):
			baseEvo = self.get_(JS.getp(baseEvo, "prevo"))
		return baseEvo
	return JS.NULL

func getLearnsetData(id: Variant = null) -> Variant:
	var learnsetData: Variant = self.learnsetCache.get_(id)
	if learnsetData:
		return learnsetData
	if not (JS.call_method(JS.getp(self.dex.data, "Learnsets"), "hasOwnProperty", [id])):
		return PSLearnset.new({"exists": false}, self.get_(id))
	learnsetData = PSLearnset.new(JS.getp(JS.getp(self.dex.data, "Learnsets"), id), self.get_(id))
	self.learnsetCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [learnsetData]))
	return learnsetData

func getPokemonGoData(id: Variant = null) -> Variant:
	return JS.getp(JS.getp(self.dex.data, "PokemonGoData"), id)

func all() -> Variant:
	if JS.truthy(self.allCache):
		return self.allCache
	var species: Variant = []
	for _k1: Variant in JS.keys(JS.getp(self.dex.data, "Pokedex")):
		var id: Variant = _k1
		species.append(self.getByID(id))
	self.allCache = species
	return self.allCache

func eggMovesOnly(child: Variant = null, father: Variant = null) -> Variant:
	if JS.seq(JS.getp(child, "baseSpecies"), (null if JS.nullish(father) else JS.getp(father, "baseSpecies"))):
		return false
	while father:
		if JS.seq(JS.getp(father, "name"), JS.getp(child, "name")):
			return false
		father = self.learnsetParent(father)
	return true
