class_name PSTeams
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

func pack(team: Variant = null) -> Variant:
	if not (JS.truthy(team)):
		return ""
	var _f1: Variant = func(ivs: Variant = null, s: Variant = null) -> Variant:
		return ("" if ((JS.seq(JS.getp(ivs, s), 31)) or ((JS.getp(ivs, s) == null))) else JS.call_method(JS.getp(ivs, s), "toString", []))
	var getIv: Variant = _f1
	var buf: Variant = ""
	var _it2: Variant = team
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var set_: Variant = _it2[_i3]
		_i3 += 1
		if buf:
			buf = buf + "]"
		buf = buf + ((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species")))
		var id: Variant = self.packName((JS.getp(set_, "species") if (JS.getp(set_, "species")) else JS.getp(set_, "name")))
		buf = buf + ("|" + ("" if JS.seq(self.packName((JS.getp(set_, "name") if (JS.getp(set_, "name")) else JS.getp(set_, "species"))), id) else id))
		buf = buf + ("|" + self.packName(JS.getp(set_, "item")))
		buf = buf + ("|" + self.packName(JS.getp(set_, "ability")))
		buf = buf + ("|" + JS.join(JS.map(JS.getp(set_, "moves"), Callable(self, "packName")), ","))
		buf = buf + ("|" + (JS.getp(set_, "nature") if (JS.getp(set_, "nature")) else ""))
		var evs: Variant = "|"
		if JS.truthy(JS.getp(set_, "evs")):
			evs = (("|" + JS.string((JS.getp(JS.getp(set_, "evs"), "hp") if JS.truthy(JS.getp(JS.getp(set_, "evs"), "hp")) else "")) + "," + JS.string((JS.getp(JS.getp(set_, "evs"), "atk") if JS.truthy(JS.getp(JS.getp(set_, "evs"), "atk")) else "")) + "," + JS.string((JS.getp(JS.getp(set_, "evs"), "def") if JS.truthy(JS.getp(JS.getp(set_, "evs"), "def")) else "")) + ",") + (JS.string((JS.getp(JS.getp(set_, "evs"), "spa") if JS.truthy(JS.getp(JS.getp(set_, "evs"), "spa")) else "")) + "," + JS.string((JS.getp(JS.getp(set_, "evs"), "spd") if JS.truthy(JS.getp(JS.getp(set_, "evs"), "spd")) else "")) + "," + JS.string((JS.getp(JS.getp(set_, "evs"), "spe") if JS.truthy(JS.getp(JS.getp(set_, "evs"), "spe")) else ""))))
		if (evs == "|,,,,,"):
			buf = buf + "|"
		else:
			buf = buf + evs
		if JS.getp(set_, "gender"):
			buf = buf + ("|" + JS.getp(set_, "gender"))
		else:
			buf = buf + "|"
		var ivs_2: Variant = "|"
		if JS.truthy(JS.getp(set_, "ivs")):
			ivs_2 = (("|" + JS.invoke(getIv, [JS.getp(set_, "ivs"), "hp"]) + "," + JS.invoke(getIv, [JS.getp(set_, "ivs"), "atk"]) + "," + JS.invoke(getIv, [JS.getp(set_, "ivs"), "def"]) + ",") + (JS.invoke(getIv, [JS.getp(set_, "ivs"), "spa"]) + "," + JS.invoke(getIv, [JS.getp(set_, "ivs"), "spd"]) + "," + JS.invoke(getIv, [JS.getp(set_, "ivs"), "spe"])))
		if (ivs_2 == "|,,,,,"):
			buf = buf + "|"
		else:
			buf = buf + ivs_2
		if JS.getp(set_, "shiny"):
			buf = buf + "|S"
		else:
			buf = buf + "|"
		if ((JS.truthy(JS.getp(set_, "level"))) and ((not JS.seq(JS.getp(set_, "level"), 100)))):
			buf = buf + ("|" + JS.string(JS.getp(set_, "level")))
		else:
			buf = buf + "|"
		if (((not (JS.getp(set_, "happiness") == null))) and ((not JS.seq(JS.getp(set_, "happiness"), 255)))):
			buf = buf + ("|" + JS.string(JS.getp(set_, "happiness")))
		else:
			buf = buf + "|"
		if ((((((((JS.getp(set_, "pokeball")) or (JS.getp(set_, "hpType")))) or (JS.getp(set_, "gigantamax")))) or ((((not (JS.getp(set_, "dynamaxLevel") == null))) and ((not JS.seq(JS.getp(set_, "dynamaxLevel"), 10))))))) or (JS.getp(set_, "teraType"))):
			buf = buf + ("," + (JS.getp(set_, "hpType") if (JS.getp(set_, "hpType")) else ""))
			buf = buf + ("," + self.packName((JS.getp(set_, "pokeball") if (JS.getp(set_, "pokeball")) else "")))
			buf = buf + ("," + ("G" if JS.getp(set_, "gigantamax") else ""))
			buf = buf + ("," + JS.string((JS.getp(set_, "dynamaxLevel") if (((not (JS.getp(set_, "dynamaxLevel") == null))) and ((not JS.seq(JS.getp(set_, "dynamaxLevel"), 10)))) else "")))
			buf = buf + ("," + (JS.getp(set_, "teraType") if (JS.getp(set_, "teraType")) else ""))
	return buf

func unpack(buf: Variant = null) -> Variant:
	if not (buf):
		return JS.NULL
	if (not (JS.type_of(buf) == "string")):
		return buf
	if ((buf.begins_with("[")) and (buf.ends_with("]"))):
		if true:
			buf = self.pack(JS.json_parse(buf))
	var team: Variant = []
	var i: Variant = 0
	var j: Variant = 0
	var count: Variant = 0
	while (count < 24):
		var set_: Variant = {}
		team.append(set_)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		JS.setp(set_, "name", JS.substring(buf, i, j))
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		var _t1: Variant = self.unpackName(JS.substring(buf, i, j), PSDexMod.Dex.species)
		JS.setp(set_, "species", (_t1 if JS.truthy(_t1) else JS.getp(set_, "name")))
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		JS.setp(set_, "item", self.unpackName(JS.substring(buf, i, j), PSDexMod.Dex.items))
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		var ability: Variant = JS.substring(buf, i, j)
		var species: Variant = PSDexMod.Dex.species.get_(JS.getp(set_, "species"))
		var _t3: Variant = null
		if JS.includes(["", "0", "1", "H", "S"], ability):
			var _t2: Variant = JS.getp(JS.getp(species, "abilities"), (ability if (ability) else "0"))
			_t3 = (_t2 if (_t2) else (("" if (ability == "") else "!!!ERROR!!!")))
		else:
			_t3 = self.unpackName(ability, PSDexMod.Dex.abilities)
		JS.setp(set_, "ability", _t3)
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		var _f4: Variant = func(name_: Variant = null) -> Variant:
			return self.unpackName(name_, PSDexMod.Dex.moves)
		JS.setp(set_, "moves", JS.map(JS.split(JS.substring(buf, i, j), ",", 24), _f4))
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		JS.setp(set_, "nature", self.unpackName(JS.substring(buf, i, j), PSDexMod.Dex.natures))
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		if (not JS.seq(j, i)):
			var evs: Variant = JS.split(JS.substring(buf, i, j), ",", 6)
			var _t5: Variant = JS.to_num(JS.getp(evs, 0))
			var _t11: Variant = (_t5 if JS.truthy(_t5) else 0)
			var _t6: Variant = JS.to_num(JS.getp(evs, 1))
			var _t12: Variant = (_t6 if JS.truthy(_t6) else 0)
			var _t7: Variant = JS.to_num(JS.getp(evs, 2))
			var _t13: Variant = (_t7 if JS.truthy(_t7) else 0)
			var _t8: Variant = JS.to_num(JS.getp(evs, 3))
			var _t14: Variant = (_t8 if JS.truthy(_t8) else 0)
			var _t9: Variant = JS.to_num(JS.getp(evs, 4))
			var _t15: Variant = (_t9 if JS.truthy(_t9) else 0)
			var _t10: Variant = JS.to_num(JS.getp(evs, 5))
			JS.setp(set_, "evs", {"hp": _t11, "atk": _t12, "def": _t13, "spa": _t14, "spd": _t15, "spe": (_t10 if JS.truthy(_t10) else 0)})
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		if (not JS.seq(i, j)):
			JS.setp(set_, "gender", JS.substring(buf, i, j))
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		if (not JS.seq(j, i)):
			var ivs: Variant = JS.split(JS.substring(buf, i, j), ",", 6)
			var _t17: Variant = null
			if (JS.getp(ivs, 0) == ""):
				_t17 = 31
			else:
				var _t16: Variant = JS.to_num(JS.getp(ivs, 0))
				_t17 = (_t16 if JS.truthy(_t16) else 0)
			var _t28: Variant = _t17
			var _t19: Variant = null
			if (JS.getp(ivs, 1) == ""):
				_t19 = 31
			else:
				var _t18: Variant = JS.to_num(JS.getp(ivs, 1))
				_t19 = (_t18 if JS.truthy(_t18) else 0)
			var _t29: Variant = _t19
			var _t21: Variant = null
			if (JS.getp(ivs, 2) == ""):
				_t21 = 31
			else:
				var _t20: Variant = JS.to_num(JS.getp(ivs, 2))
				_t21 = (_t20 if JS.truthy(_t20) else 0)
			var _t30: Variant = _t21
			var _t23: Variant = null
			if (JS.getp(ivs, 3) == ""):
				_t23 = 31
			else:
				var _t22: Variant = JS.to_num(JS.getp(ivs, 3))
				_t23 = (_t22 if JS.truthy(_t22) else 0)
			var _t31: Variant = _t23
			var _t25: Variant = null
			if (JS.getp(ivs, 4) == ""):
				_t25 = 31
			else:
				var _t24: Variant = JS.to_num(JS.getp(ivs, 4))
				_t25 = (_t24 if JS.truthy(_t24) else 0)
			var _t32: Variant = _t25
			var _t27: Variant = null
			if (JS.getp(ivs, 5) == ""):
				_t27 = 31
			else:
				var _t26: Variant = JS.to_num(JS.getp(ivs, 5))
				_t27 = (_t26 if JS.truthy(_t26) else 0)
			JS.setp(set_, "ivs", {"hp": _t28, "atk": _t29, "def": _t30, "spa": _t31, "spd": _t32, "spe": _t27})
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		if (not JS.seq(i, j)):
			JS.setp(set_, "shiny", true)
		i = (j + 1)
		j = JS.str_index_of(buf, "|", i)
		if (j < 0):
			return JS.NULL
		if (not JS.seq(i, j)):
			JS.setp(set_, "level", JS.parse_int(JS.substring(buf, i, j)))
		i = (j + 1)
		j = JS.str_index_of(buf, "]", i)
		var misc: Variant = null
		if (j < 0):
			if (i < buf.length()):
				misc = JS.split(JS.substring(buf, i), ",", 6)
		else:
			if (not JS.seq(i, j)):
				misc = JS.split(JS.substring(buf, i, j), ",", 6)
		if JS.truthy(misc):
			JS.setp(set_, "happiness", ((JS.to_num(JS.getp(misc, 0)) if JS.getp(misc, 0) else 255)))
			JS.setp(set_, "hpType", (JS.getp(misc, 1) if (JS.getp(misc, 1)) else ""))
			JS.setp(set_, "pokeball", self.unpackName((JS.getp(misc, 2) if (JS.getp(misc, 2)) else ""), PSDexMod.Dex.items))
			JS.setp(set_, "gigantamax", (not not (JS.getp(misc, 3))))
			JS.setp(set_, "dynamaxLevel", ((JS.to_num(JS.getp(misc, 4)) if JS.getp(misc, 4) else 10)))
			JS.setp(set_, "teraType", JS.getp(misc, 5))
		if (j < 0):
			break
		i = (j + 1)
		count = count + 1
	return team

func packName(name_: Variant = null) -> Variant:
	if not (name_):
		return ""
	return JS.replace(name_, JS.regex("[^A-Za-z0-9]+", "g"), "")

func unpackName(name_: Variant = null, dexTable: Variant = null) -> Variant:
	if not (name_):
		return ""
	if JS.truthy(dexTable):
		var obj: Variant = JS.call_method(dexTable, "get", [name_])
		if JS.truthy(JS.getp(obj, "exists")):
			return JS.getp(obj, "name")
	return JS.replace(JS.replace(JS.replace(name_, JS.regex("([0-9]+)", "g"), " $1 "), JS.regex("([A-Z])", "g"), " $1"), JS.regex("[ ][ ]", "g"), " ").strip_edges()

func export(team: Variant = null, options: Variant = null) -> Variant:
	var output: Variant = ""
	var _it1: Variant = team
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var set_: Variant = _it1[_i2]
		_i2 += 1
		output = output + (self.exportSet(set_, options) + "\n")
	return output

func exportSet(set_: Variant = null, _p1: Variant = null) -> Variant:
	if _p1 == null:
		_p1 = {}
	var hideStats: Variant = JS.getp(_p1, "hideStats")
	var removeNicknames: Variant = JS.getp(_p1, "removeNicknames")
	var useStatPoints: Variant = JS.getp(_p1, "useStatPoints")
	var out: Variant = ""
	if (((((JS.type_of(removeNicknames) == "function")) and (JS.getp(set_, "name")))) and ((not JS.seq(JS.getp(set_, "name"), JS.getp(set_, "species"))))):
		var _t2: Variant = JS.invoke(removeNicknames, [JS.getp(set_, "name")])
		JS.setp(set_, "name", (_t2 if (_t2) else JS.getp(set_, "species")))
	if ((((JS.getp(set_, "name")) and ((not JS.seq(JS.getp(set_, "name"), JS.getp(set_, "species")))))) and ((not JS.seq(removeNicknames, true)))):
		out = out + (JS.getp(set_, "name") + " (" + JS.getp(set_, "species") + ")")
	else:
		out = out + JS.getp(set_, "species")
	if (JS.getp(set_, "gender") == "M"):
		out = out + " (M)"
	if (JS.getp(set_, "gender") == "F"):
		out = out + " (F)"
	if JS.getp(set_, "item"):
		out = out + (" @ " + JS.getp(set_, "item"))
	out = out + "  \n"
	if JS.getp(set_, "ability"):
		out = out + ("Ability: " + JS.getp(set_, "ability") + "  \n")
	if ((JS.truthy(JS.getp(set_, "level"))) and ((not JS.seq(JS.getp(set_, "level"), 100)))):
		out = out + ("Level: " + JS.string(JS.getp(set_, "level")) + "  \n")
	if JS.getp(set_, "shiny"):
		out = out + "Shiny: Yes  \n"
	if (((((JS.type_of(JS.getp(set_, "happiness")) == "number")) and ((not JS.seq(JS.getp(set_, "happiness"), 255))))) and (not (JS.is_nan_(JS.getp(set_, "happiness"))))):
		out = out + ("Happiness: " + JS.string(JS.getp(set_, "happiness")) + "  \n")
	if JS.getp(set_, "pokeball"):
		out = out + ("Pokeball: " + JS.getp(set_, "pokeball") + "  \n")
	if JS.getp(set_, "hpType"):
		out = out + ("Hidden Power: " + JS.getp(set_, "hpType") + "  \n")
	if (((((JS.type_of(JS.getp(set_, "dynamaxLevel")) == "number")) and ((not JS.seq(JS.getp(set_, "dynamaxLevel"), 10))))) and (not (JS.is_nan_(JS.getp(set_, "dynamaxLevel"))))):
		out = out + ("Dynamax Level: " + JS.string(JS.getp(set_, "dynamaxLevel")) + "  \n")
	if JS.getp(set_, "gigantamax"):
		out = out + "Gigantamax: Yes  \n"
	if ((JS.getp(set_, "teraType")) and (not (useStatPoints))):
		out = out + ("Tera Type: " + JS.getp(set_, "teraType") + "  \n")
	if not (hideStats):
		if JS.truthy(JS.getp(set_, "evs")):
			var _f3: Variant = func(stat: Variant = null) -> Variant:
				return ((JS.string(JS.getp(JS.getp(set_, "evs"), stat)) + " " + JS.getp(PSDexMod.Dex.stats.shortNames, stat)) if JS.truthy(JS.getp(JS.getp(set_, "evs"), stat)) else "")
			var stats: Variant = JS.filter(JS.map(PSDexMod.Dex.stats.ids(), _f3), JS.truthy)
			if JS.truthy(stats.size()):
				out = out + ("EVs: " + JS.join(stats, " / ") + "  \n")
		if JS.getp(set_, "nature"):
			out = out + (JS.getp(set_, "nature") + " Nature  \n")
		if JS.truthy(JS.getp(set_, "ivs")):
			var _f4: Variant = func(stat_2: Variant = null) -> Variant:
				return ((JS.string((JS.getp(JS.getp(set_, "ivs"), stat_2) if JS.truthy(JS.getp(JS.getp(set_, "ivs"), stat_2)) else 0)) + " " + JS.getp(PSDexMod.Dex.stats.shortNames, stat_2)) if (((not JS.seq(JS.getp(JS.getp(set_, "ivs"), stat_2), 31))) and ((not (JS.getp(JS.getp(set_, "ivs"), stat_2) == null)))) else "")
			var stats_2: Variant = JS.filter(JS.map(PSDexMod.Dex.stats.ids(), _f4), JS.truthy)
			if JS.truthy(stats_2.size()):
				out = out + ("IVs: " + JS.join(stats_2, " / ") + "  \n")
	var _it5: Variant = JS.getp(set_, "moves")
	var _i6: Variant = 0
	while _i6 < _it5.size():
		var move: Variant = _it5[_i6]
		_i6 += 1
		if ((move.begins_with("Hidden Power ")) and ((not (JS.char_at(move, 13) == "[")))):
			move = ("Hidden Power [" + JS.str_slice(move, 13) + "]")
		out = out + ("- " + move + "  \n")
	return out

func parseExportedTeamLine(line: Variant = null, isFirstLine: Variant = null, set_: Variant = null, aggressive: Variant = null) -> Variant:
	if isFirstLine:
		var item: Variant = null
		var _t1: Variant = JS.split(line, " @ ")
		line = JS.getp(_t1, 0)
		item = JS.getp(_t1, 1)
		if item:
			JS.setp(set_, "item", item)
			if JS.seq(JS.invoke(PSDexMod.toID, [JS.getp(set_, "item")]), "noitem"):
				JS.setp(set_, "item", "")
		if line.ends_with(" (M)"):
			JS.setp(set_, "gender", "M")
			line = JS.str_slice(line, 0, -4)
		if line.ends_with(" (F)"):
			JS.setp(set_, "gender", "F")
			line = JS.str_slice(line, 0, -4)
		if ((line.ends_with(")")) and (line.contains("("))):
			var _t2: Variant = JS.split(JS.str_slice(line, 0, -1), "(")
			var name_: Variant = JS.getp(_t2, 0)
			var species: Variant = JS.getp(_t2, 1)
			JS.setp(set_, "species", JS.getp(PSDexMod.Dex.species.get_(species), "name"))
			JS.setp(set_, "name", name_.strip_edges())
		else:
			JS.setp(set_, "species", JS.getp(PSDexMod.Dex.species.get_(line), "name"))
			JS.setp(set_, "name", "")
	elif line.begins_with("Trait: "):
		line = JS.str_slice(line, 7)
		JS.setp(set_, "ability", (JS.invoke(PSDexMod.toID, [line]) if aggressive else line))
	elif line.begins_with("Ability: "):
		line = JS.str_slice(line, 9)
		JS.setp(set_, "ability", (JS.invoke(PSDexMod.toID, [line]) if aggressive else line))
	elif (line == "Shiny: Yes"):
		JS.setp(set_, "shiny", true)
	elif line.begins_with("Level: "):
		line = JS.str_slice(line, 7)
		JS.setp(set_, "level", JS.to_num(line))
	elif line.begins_with("Happiness: "):
		line = JS.str_slice(line, 11)
		JS.setp(set_, "happiness", JS.to_num(line))
	elif line.begins_with("Pokeball: "):
		line = JS.str_slice(line, 10)
		JS.setp(set_, "pokeball", (JS.invoke(PSDexMod.toID, [line]) if aggressive else line))
	elif line.begins_with("Hidden Power: "):
		line = JS.str_slice(line, 14)
		JS.setp(set_, "hpType", (JS.invoke(PSDexMod.toID, [line]) if aggressive else line))
	elif line.begins_with("Tera Type: "):
		line = JS.str_slice(line, 11)
		JS.setp(set_, "teraType", (JS.replace(line, JS.regex("[^a-zA-Z0-9]", "g"), "") if aggressive else line))
	elif (line == "Gigantamax: Yes"):
		JS.setp(set_, "gigantamax", true)
	elif line.begins_with("EVs: "):
		line = JS.str_slice(line, 5)
		var evLines: Variant = JS.split(line, "/")
		JS.setp(set_, "evs", {"hp": 0, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0})
		var _it3: Variant = evLines
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var evLine: Variant = _it3[_i4]
			_i4 += 1
			var _t5: Variant = JS.split(evLine.strip_edges(), " ")
			var statValue: Variant = JS.getp(_t5, 0)
			var statName: Variant = JS.getp(_t5, 1)
			var statid: Variant = PSDexMod.Dex.stats.getID(statName)
			if not (statid):
				continue
			var value: Variant = JS.parse_int(statValue)
			JS.setp(JS.getp(set_, "evs"), statid, value)
	elif line.begins_with("IVs: "):
		line = JS.str_slice(line, 5)
		var ivLines: Variant = JS.split(line, "/")
		JS.setp(set_, "ivs", {"hp": 31, "atk": 31, "def": 31, "spa": 31, "spd": 31, "spe": 31})
		var _it6: Variant = ivLines
		var _i7: Variant = 0
		while _i7 < _it6.size():
			var ivLine: Variant = _it6[_i7]
			_i7 += 1
			var _t8: Variant = JS.split(ivLine.strip_edges(), " ")
			var statValue_2: Variant = JS.getp(_t8, 0)
			var statName_2: Variant = JS.getp(_t8, 1)
			var statid_2: Variant = PSDexMod.Dex.stats.getID(statName_2)
			if not (statid_2):
				continue
			var value_2: Variant = JS.parse_int(statValue_2)
			if JS.is_nan_(value_2):
				value_2 = 31
			JS.setp(JS.getp(set_, "ivs"), statid_2, value_2)
	elif JS.regex("^[A-Za-z]+ (N|n)ature", "").test(line):
		var natureIndex: Variant = line.find(" Nature")
		if JS.seq(natureIndex, -1):
			natureIndex = line.find(" nature")
		if JS.seq(natureIndex, -1):
			return null
		line = JS.substr(line, 0, natureIndex)
		if (not (line == "undefined")):
			JS.setp(set_, "nature", (JS.invoke(PSDexMod.toID, [line]) if aggressive else line))
	elif ((line.begins_with("-")) or (line.begins_with("~"))):
		line = JS.str_slice(line, (2 if (JS.char_at(line, 1) == " ") else 1))
		if line.begins_with("Hidden Power ["):
			var hpType: Variant = JS.str_slice(line, 14, -1)
			line = ("Hidden Power " + hpType)
			if ((not (JS.truthy(JS.getp(set_, "ivs")))) and (PSDexMod.Dex.types.isName(hpType))):
				JS.setp(set_, "ivs", {"hp": 31, "atk": 31, "def": 31, "spa": 31, "spd": 31, "spe": 31})
				var _t9: Variant = JS.getp(PSDexMod.Dex.types.get_(hpType), "HPivs")
				var hpIVs: Variant = (_t9 if JS.truthy(_t9) else {})
				for _k10: Variant in JS.keys(hpIVs):
					var statid_3: Variant = _k10
					JS.setp(JS.getp(set_, "ivs"), statid_3, JS.getp(hpIVs, statid_3))
		if (((line == "Frustration")) and ((JS.getp(set_, "happiness") == null))):
			JS.setp(set_, "happiness", 0)
		JS.getp(set_, "moves").append(line)
	return null

func import(buffer: Variant = null, aggressive: Variant = null) -> Variant:
	var sanitize: Variant = (PSDexMod.toID if aggressive else Callable(PSDexMod.Dex, "getName"))
	if buffer.begins_with("["):
		if true:
			var team: Variant = JS.json_parse(buffer)
			if not ((team is Array)):
				JS.throw_error(JS.error("Team should be an Array but isn't", "Error"))
				return null
			var _it1: Variant = team
			var _i2: Variant = 0
			while _i2 < _it1.size():
				var set_: Variant = _it1[_i2]
				_i2 += 1
				JS.setp(set_, "name", JS.invoke(sanitize, [JS.getp(set_, "name")]))
				JS.setp(set_, "species", JS.invoke(sanitize, [JS.getp(set_, "species")]))
				JS.setp(set_, "item", JS.invoke(sanitize, [JS.getp(set_, "item")]))
				JS.setp(set_, "ability", JS.invoke(sanitize, [JS.getp(set_, "ability")]))
				JS.setp(set_, "gender", JS.invoke(sanitize, [JS.getp(set_, "gender")]))
				JS.setp(set_, "nature", JS.invoke(sanitize, [JS.getp(set_, "nature")]))
				var evs: Variant = {"hp": 0, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}
				if JS.truthy(JS.getp(set_, "evs")):
					for _k3: Variant in JS.keys(evs):
						var statid: Variant = _k3
						if (JS.type_of(JS.getp(JS.getp(set_, "evs"), statid)) == "number"):
							JS.setp(evs, statid, JS.getp(JS.getp(set_, "evs"), statid))
				JS.setp(set_, "evs", evs)
				var ivs: Variant = {"hp": 31, "atk": 31, "def": 31, "spa": 31, "spd": 31, "spe": 31}
				if JS.truthy(JS.getp(set_, "ivs")):
					for _k4: Variant in JS.keys(ivs):
						var statid_2: Variant = _k4
						if (JS.type_of(JS.getp(JS.getp(set_, "ivs"), statid_2)) == "number"):
							JS.setp(ivs, statid_2, JS.getp(JS.getp(set_, "ivs"), statid_2))
				JS.setp(set_, "ivs", ivs)
				if not ((JS.getp(set_, "moves") is Array)):
					JS.setp(set_, "moves", [])
				else:
					JS.setp(set_, "moves", JS.call_method(JS.getp(set_, "moves"), "map", [sanitize]))
			return team
	var lines: Variant = JS.split(buffer, "\n")
	var sets: Variant = []
	var curSet: Variant = JS.NULL
	while ((JS.truthy(lines.size())) and (not (JS.getp(lines, 0)))):
		lines.pop_front()
	while ((JS.truthy(lines.size())) and (not (JS.getp(lines, (lines.size() - 1))))):
		lines.pop_back()
	if ((JS.seq(lines.size(), 1)) and (JS.getp(lines, 0).contains("|"))):
		return self.unpack(JS.getp(lines, 0))
	var _it5: Variant = lines
	var _i6: Variant = 0
	while _i6 < _it5.size():
		var line: Variant = _it5[_i6]
		_i6 += 1
		line = line.strip_edges()
		if (((line == "")) or ((line == "---"))):
			curSet = JS.NULL
		elif line.begins_with("==="):
			pass
		elif not (JS.truthy(curSet)):
			curSet = {"name": "", "species": "", "item": "", "ability": "", "gender": "", "nature": "", "evs": {"hp": 0, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}, "ivs": {"hp": 31, "atk": 31, "def": 31, "spa": 31, "spd": 31, "spe": 31}, "level": 100, "moves": []}
			sets.append(curSet)
			self.parseExportedTeamLine(line, true, curSet, aggressive)
		else:
			self.parseExportedTeamLine(line, false, curSet, aggressive)
	return sets

func getGenerator(format: Variant = null, seed_: Variant = null) -> Variant:
	if seed_ == null:
		seed_ = JS.NULL
	var TeamGenerator: Variant = null
	format = PSDexMod.Dex.formats.get_(format)
	var mod: Variant = JS.getp(format, "mod")
	if (JS.getp(format, "mod") == "monkeyspaw"):
		mod = "gen9"
	var formatID: Variant = JS.invoke(PSDexMod.toID, [format])
	if (mod == "gen9ssb"):
		TeamGenerator = JS.getp(JS.require("data/mods/gen9ssb/random-teams"), "default")
	elif (mod == "afd"):
		TeamGenerator = JS.getp(JS.require("data/mods/afd/random-teams"), "default")
	elif JS.call_method(formatID, "includes", ["gen9babyrandombattle"]):
		TeamGenerator = JS.getp(JS.require("data/random-battles/gen9baby/teams"), "default")
	elif ((JS.call_method(formatID, "includes", ["gen9randombattle"])) and ((null if JS.nullish(JS.getp(format, "ruleTable")) else JS.call_method(JS.getp(format, "ruleTable"), "has", ["+tag:cap"])))):
		TeamGenerator = JS.getp(JS.require("data/random-battles/gen9cap/teams"), "default")
	elif JS.call_method(formatID, "includes", ["gen9freeforallrandombattle"]):
		TeamGenerator = JS.getp(JS.require("data/random-battles/gen9ffa/teams"), "default")
	else:
		TeamGenerator = JS.getp(JS.require(JS.resolve_path("sim", ("../data/random-battles/" + mod + "/teams"))), "default")
	return TeamGenerator.new(format, seed_)

func generate(format: Variant = null, options: Variant = null) -> Variant:
	if options == null:
		options = JS.NULL
	return JS.call_method(self.getGenerator(format, (null if JS.nullish(options) else JS.getp(options, "seed"))), "getTeam", [options])
