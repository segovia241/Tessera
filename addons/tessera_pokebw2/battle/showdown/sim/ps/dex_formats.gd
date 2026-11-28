class_name PSDexFormats
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var dex: Variant = null
var rulesetCache: Variant = null
var formatsListCache: Variant = null
const _CTOR_FIELDS_PSDexFormats: Dictionary = {"dex": true, "formatsListCache": true, "rulesetCache": true}

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.rulesetCache = JSMap.new()
	self.dex = dex
	self.formatsListCache = JS.NULL

func load() -> Variant:
	if not (self.dex.isBase):
		JS.throw_error(JS.string("This should only be run on the base mod"))
		return null
	self.dex.includeMods()
	if JS.truthy(self.formatsListCache):
		return self
	var formatsList: Variant = []
	var Formats: Variant = JS.deep_clone(PSFormatsList.Formats)
	var section: Variant = ""
	var column: Variant = 1
	for i: int in Formats.size():
		var format: Variant = Formats[i]
		var id: Variant = PSDexDataMod.toID(JS.getp(format, "name"))
		if JS.truthy(JS.getp(format, "section")):
			section = JS.getp(format, "section")
		if JS.truthy(JS.getp(format, "column")):
			column = JS.getp(format, "column")
		if (not (JS.truthy(JS.getp(format, "name")))) and (JS.truthy(JS.getp(format, "section"))):
			continue
		if not (JS.truthy(id)):
			JS.throw_error("Format #%d must have a name with alphanumeric characters" % (i + 1))
			return null
		if not (JS.truthy(JS.getp(format, "section"))):
			JS.setp(format, "section", section)
		if not (JS.truthy(JS.getp(format, "column"))):
			JS.setp(format, "column", column)
		if self.rulesetCache.has(id):
			JS.throw_error("Format #%d has a duplicate ID: '%s'" % [i + 1, id])
			return null
		JS.setp(format, "effectType", "Format")
		JS.setp(format, "baseRuleset", (JS.arr_slice(JS.getp(format, "ruleset")) if JS.truthy(JS.getp(format, "ruleset")) else []))
		for k: Variant in ["challengeShow", "searchShow", "tournamentShow"]:
			if JS.getp(format, k) == null:
				JS.setp(format, k, true)
		for k: Variant in ["bestOfDefault", "teraPreviewDefault", "itemClauseDefault"]:
			if JS.getp(format, k) == null:
				JS.setp(format, k, false)
		if (JS.getp(format, "mod") == null):
			JS.setp(format, "mod", "gen9")
		if not (JS.truthy(JS.getp(self.dex.dexes, JS.getp(format, "mod")))):
			continue
		self.checkDeprecated(format)
		var ruleset: Variant = PSFormat.new(format)
		self.rulesetCache.set_(id, ruleset)
		formatsList.append(ruleset)
	self.formatsListCache = formatsList
	return self

func checkDeprecated(format: Variant = null) -> Variant:
	if JS.truthy(JS.getp(format, "cupLevelLimit")):
		JS.throw_error(JS.error("cupLevelLimit.range[0], cupLevelLimit.range[1], cupLevelLimit.total are now rules, respectively: \"Min Level = NUMBER\", \"Max Level = NUMBER\", and \"Max Total Level = NUMBER\"", "Error"))
		return null
	if JS.truthy(JS.getp(format, "teamLength")):
		JS.throw_error(JS.error("teamLength.validate[0], teamLength.validate[1], teamLength.battle are now rules, respectively: \"Min Team Size = NUMBER\", \"Max Team Size = NUMBER\", and \"Picked Team Size = NUMBER\"", "Error"))
		return null
	if JS.truthy(JS.getp(format, "minSourceGen")):
		JS.throw_error(JS.error("minSourceGen is now a rule: \"Min Source Gen = NUMBER\"", "Error"))
		return null
	if JS.truthy(JS.getp(format, "maxLevel")):
		JS.throw_error(JS.error("maxLevel is now a rule: \"Max Level = NUMBER\"", "Error"))
		return null
	if JS.truthy(JS.getp(format, "defaultLevel")):
		JS.throw_error(JS.error("defaultLevel is now a rule: \"Default Level = NUMBER\"", "Error"))
		return null
	if JS.truthy(JS.getp(format, "forcedLevel")):
		JS.throw_error(JS.error("forcedLevel is now a rule: \"Adjust Level = NUMBER\"", "Error"))
		return null
	if JS.truthy(JS.getp(format, "maxForcedLevel")):
		JS.throw_error(JS.error("maxForcedLevel is now a rule: \"Adjust Level Down = NUMBER\"", "Error"))
		return null
	return null

func validate(name_: Variant = null) -> Variant:
	if (name_.length() > (32 * 1024)):
		JS.throw_error(JS.error("Custom formats must be at most 32 KB long.", "Error"))
		return null
	var _t1: Variant = JS.split(name_, "@@@", 2)
	var formatName: Variant = JS.getp(_t1, 0)
	var customRulesString: Variant = JS.getp(_t1, 1)
	var format: Variant = self.get_(formatName)
	if (not (JS.getp(format, "effectType") == "Format")):
		JS.throw_error(JS.error(("Unrecognized format \"" + formatName + "\""), "Error"))
		return null
	if not (customRulesString):
		return JS.getp(format, "id")
	var ruleTable: Variant = self.getRuleTable(format)
	var hasCustomRules: Variant = [false]
	var hasPokemonRule: Variant = [false]
	var _f2: Variant = func(rule: Variant = null) -> Variant:
		rule = JS.replace(rule, JS.regex("[\\r\\n|]*", "g"), "").strip_edges()
		var ruleSpec: Variant = self.validateRule(rule)
		if (JS.type_of(ruleSpec) == "string"):
			if (((ruleSpec == "-tag:allpokemon")) or ((ruleSpec == "+tag:allpokemon"))):
				if hasPokemonRule[0]:
					JS.throw_error(JS.error("You can't ban/unban pokemon before banning/unbanning all Pokemon.", "Error"))
					return null
			if self.isPokemonRule(ruleSpec):
				hasPokemonRule[0] = true
		if (((not (JS.type_of(ruleSpec) == "string"))) or (not (JS.call_method(ruleTable, "has", [ruleSpec])))):
			hasCustomRules[0] = true
		return rule
	var customRules: Variant = JS.map(JS.split(customRulesString, ","), _f2)
	if not (hasCustomRules[0]):
		JS.throw_error(JS.error("None of your custom rules change anything", "Error"))
		return null
	var validatedFormatid: Variant = ((JS.string(JS.getp(format, "id")) + "@@@") + JS.join(customRules, ","))
	var moddedFormat: Variant = self.get_(validatedFormatid, true)
	self.getRuleTable(moddedFormat)
	return validatedFormatid

func get_(name_: Variant = null, isTrusted: Variant = null) -> Variant:
	if isTrusted == null:
		isTrusted = false
	if ((name_) and ((not (JS.type_of(name_) == "string")))):
		return name_
	name_ = ((name_ if (name_) else "")).strip_edges()
	var id: Variant = PSDexDataMod.toID(name_)
	if not (name_.contains("@@@")):
		var ruleset: Variant = self.rulesetCache.get_(id)
		if ruleset:
			return ruleset
	if JS.truthy(self.dex.getAlias(id)):
		id = self.dex.getAlias(id)
		name_ = id
	if JS.call_method(JS.getp(self.dex.data, "Rulesets"), "hasOwnProperty", [(PSDexFormatsMod.DEFAULT_MOD + JS.string(id))]):
		id = ((PSDexFormatsMod.DEFAULT_MOD + JS.string(id)))
	var supplementaryAttributes: Variant = JS.NULL
	if name_.contains("@@@"):
		if not (isTrusted):
			if true:
				name_ = self.validate(name_)
				isTrusted = true
		var _t1: Variant = JS.split(name_, "@@@", 2)
		var newName: Variant = JS.getp(_t1, 0)
		var customRulesString: Variant = JS.getp(_t1, 1)
		name_ = newName.strip_edges()
		id = PSDexDataMod.toID(name_)
		if ((isTrusted) and (customRulesString)):
			supplementaryAttributes = {"customRules": JS.split(customRulesString, ","), "searchShow": false}
	var effect: Variant = null
	if JS.call_method(JS.getp(self.dex.data, "Rulesets"), "hasOwnProperty", [id]):
		effect = PSFormat.new(JS.merge([{"name": name_}, JS.getp(JS.getp(self.dex.data, "Rulesets"), id), supplementaryAttributes]))
	else:
		effect = PSFormat.new({"id": id, "name": name_, "exists": false})
	return effect

func all() -> Variant:
	self.load()
	return self.formatsListCache

func isPokemonRule(ruleSpec: Variant = null) -> Variant:
	if JS.str_slice(ruleSpec, 1).begins_with("numtag:"):
		var _t1: Variant = JS.regex("([a-z0-9]+)", "i").exec(ruleSpec)
		var tagid: Variant = (null if JS.nullish(_t1) else JS.getp(_t1, 1))
		if not (JS.truthy(tagid)):
			return false
		var tag: Variant = JS.getp(PSTags.Tags, tagid)
		if not (JS.truthy(tag)):
			return false
		return (not not (((JS.truthy(JS.getp(tag, "speciesNumCol"))) or (JS.truthy(JS.getp(tag, "genericNumCol"))))))
	return (((((JS.str_slice(ruleSpec, 1).begins_with("tag:")) or (JS.str_slice(ruleSpec, 1).begins_with("pokemon:")))) or (JS.str_slice(ruleSpec, 1).begins_with("basepokemon:"))))

func getRuleTable(format: Variant = null, depth: Variant = null, repeals: Variant = null) -> Variant:
	if depth == null:
		depth = 1
	if ((JS.getp(format, "ruleTable")) and (not (JS.truthy(repeals)))):
		return JS.getp(format, "ruleTable")
	if (JS.getp(format, "name").length() > 50):
		JS.throw_error(JS.error(("Format \"" + JS.getp(format, "name") + "\" has a name longer than 50 characters"), "Error"))
		return null
	if JS.seq(depth, 1):
		var dex: Variant = self.dex.mod(JS.getp(format, "mod"))
		if (not JS.seq(dex, self.dex)):
			return dex.formats.getRuleTable(format, 2, repeals)
	var ruleTable: Variant = PSRuleTable.new()
	var ruleset: Variant = JS.arr_slice(JS.getp(format, "ruleset"))
	var _it1: Variant = JS.getp(format, "banlist")
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ban: Variant = _it1[_i2]
		_i2 += 1
		ruleset.append(("-" + ban))
	var _it3: Variant = JS.getp(format, "restricted")
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var ban_2: Variant = _it3[_i4]
		_i4 += 1
		ruleset.append(("*" + ban_2))
	var _it5: Variant = JS.getp(format, "unbanlist")
	var _i6: Variant = 0
	while _i6 < _it5.size():
		var ban_3: Variant = _it5[_i6]
		_i6 += 1
		ruleset.append(("+" + ban_3))
	if JS.truthy(JS.getp(format, "customRules")):
		JS.push(ruleset, JS.iter(JS.getp(format, "customRules")))
	if JS.truthy(JS.getp(format, "checkCanLearn")):
		ruleTable.checkCanLearn = [JS.getp(format, "checkCanLearn"), JS.getp(format, "name")]
	if JS.truthy(JS.getp(format, "onChooseTeam")):
		ruleTable.onChooseTeam = [JS.getp(format, "onChooseTeam"), JS.getp(format, "name")]
	var _f7: Variant = func(rule: Variant = null) -> Variant:
		return self.validateRule(rule, format)
	var ruleSpecs: Variant = JS.map(ruleset, _f7)
	var _it8: Variant = ruleSpecs
	var _i9: Variant = 0
	while _i9 < _it8.size():
		var ruleSpec: Variant = _it8[_i9]
		_i9 += 1
		if (not (JS.type_of(ruleSpec) == "string")):
			continue
		if ruleSpec.begins_with("^"):
			ruleSpec = JS.str_slice(ruleSpec, 1)
		if ((ruleSpec.begins_with("!")) and (not (ruleSpec.begins_with("!!")))):
			if not JS.truthy(repeals):
				repeals = JSMap.new()
			repeals.set_(JS.str_slice(ruleSpec, 1), depth)
	var _f10: Variant = func(r: Variant = null) -> Variant:
		return JS.seq(r, "+tag:allpokemon")
	var skipPokemonBans: Variant = JS.filter(ruleSpecs, _f10).size()
	var hasPokemonBans: Variant = false
	var warnForNoPokemonBans: Variant = ((not (not (JS.truthy(skipPokemonBans)))) and (not (JS.truthy(JS.getp(format, "customRules")))))
	var _f11: Variant = func(r_2: Variant = null) -> Variant:
		return JS.seq(r_2, "-tag:allpokemon")
	skipPokemonBans = skipPokemonBans + JS.filter(ruleSpecs, _f11).size()
	var _it12: Variant = ruleSpecs
	var _i13: Variant = 0
	while _i13 < _it12.size():
		var ruleSpec_2: Variant = _it12[_i13]
		_i13 += 1
		if (not (JS.type_of(ruleSpec_2) == "string")):
			if JS.seq(JS.getp(ruleSpec_2, 0), "complexTeamBan"):
				var complexTeamBan: Variant = JS.arr_slice(ruleSpec_2, 1)
				ruleTable.addComplexTeamBan(JS.getp(complexTeamBan, 0), JS.getp(complexTeamBan, 1), JS.getp(complexTeamBan, 2), JS.getp(complexTeamBan, 3))
			elif JS.seq(JS.getp(ruleSpec_2, 0), "complexBan"):
				var complexBan: Variant = JS.arr_slice(ruleSpec_2, 1)
				ruleTable.addComplexBan(JS.getp(complexBan, 0), JS.getp(complexBan, 1), JS.getp(complexBan, 2), JS.getp(complexBan, 3))
			else:
				JS.throw_error(JS.error(("Unrecognized rule spec " + JS.join(ruleSpec_2, ",")), "Error"))
				return null
			continue
		var noWarn: Variant = ruleSpec_2.begins_with("^")
		if noWarn:
			ruleSpec_2 = JS.str_slice(ruleSpec_2, 1)
		if ((ruleSpec_2.begins_with("!")) and (not (ruleSpec_2.begins_with("!!")))):
			var repealDepth: Variant = repeals.get_(JS.str_slice(ruleSpec_2, 1))
			if (repealDepth == null):
				JS.throw_error(JS.error(("Multiple \"" + ruleSpec_2 + "\" rules in " + JS.getp(format, "name")), "Error"))
				return null
			if ((JS.seq(repealDepth, depth)) and (not (noWarn))):
				JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" did nothing because \"" + JS.str_slice(ruleSpec_2, 1) + "\" is not in effect"), "Error"))
				return null
			if JS.seq(repealDepth, (-depth)):
				repeals.delete(JS.str_slice(ruleSpec_2, 1))
			continue
		if "+*-".contains(JS.char_at(ruleSpec_2, 0)):
			if JS.call_method(ruleTable, "has", [ruleSpec_2]):
				var _t14: Variant = JS.call_method(ruleTable, "get", [ruleSpec_2])
				JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" in \"" + JS.getp(format, "name") + "\" already exists in \"" + (_t14 if (_t14) else JS.getp(format, "name")) + "\""), "Error"))
				return null
			if JS.truthy(skipPokemonBans):
				if (((ruleSpec_2 == "-tag:allpokemon")) or ((ruleSpec_2 == "+tag:allpokemon"))):
					skipPokemonBans = skipPokemonBans - 1
				elif self.isPokemonRule(ruleSpec_2):
					if not (JS.truthy(JS.getp(format, "customRules"))):
						JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" must go after any \"All Pokemon\" rule in " + JS.getp(format, "name") + " (\"+All Pokemon\" should go in ruleset, not unbanlist)"), "Error"))
						return null
					continue
			var _it15: Variant = JS.iter("+*-")
			var _i16: Variant = 0
			while _i16 < _it15.size():
				var prefix: Variant = _it15[_i16]
				_i16 += 1
				JS.call_method(ruleTable, "delete", [(prefix + JS.str_slice(ruleSpec_2, 1))])
			JS.call_method(ruleTable, "set", [ruleSpec_2, ""])
			continue
		var _t17: Variant = JS.split(ruleSpec_2, "=")
		var formatid: Variant = JS.getp(_t17, 0)
		var value: Variant = JS.getp(_t17, 1)
		var subformat: Variant = self.get_(formatid)
		var repealAndReplace: Variant = ruleSpec_2.begins_with("!!")
		if (null if JS.nullish(repeals) else repeals.has(JS.getp(subformat, "id"))):
			repeals.set_(JS.getp(subformat, "id"), (-JS.num(abs(repeals.get_(JS.getp(subformat, "id"))))))
			continue
		if JS.getp(subformat, "hasValue"):
			if (value == null):
				JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" should have a value (like \"" + ruleSpec_2 + " = something\")"), "Error"))
				return null
			if (value == "Current Gen"):
				value = (JS.string(self.dex.gen))
			if ((((JS.seq(JS.getp(subformat, "id"), "pickedteamsize")) or (JS.seq(JS.getp(subformat, "id"), "evlimit")))) and ((value == "Auto"))):
				pass
			elif ((JS.seq(JS.getp(subformat, "hasValue"), "integer")) or (JS.seq(JS.getp(subformat, "hasValue"), "positive-integer"))):
				var intValue: Variant = JS.parse_int(value)
				if ((JS.is_nan_(intValue)) or ((not JS.seq(value, (JS.string(intValue)))))):
					JS.throw_error(JS.error(("In rule \"" + ruleSpec_2 + "\", \"" + value + "\" must be an integer number."), "Error"))
					return null
			if JS.seq(JS.getp(subformat, "hasValue"), "positive-integer"):
				if JS.seq(JS.parse_int(value), 0):
					JS.throw_error(JS.error(("In rule \"" + ruleSpec_2 + "\", \"" + value + "\" must be positive (to remove it, use the rule \"! " + JS.getp(subformat, "name") + "\")."), "Error"))
					return null
				if (JS.parse_int(value) <= 0):
					JS.throw_error(JS.error(("In rule \"" + ruleSpec_2 + "\", \"" + value + "\" must be positive."), "Error"))
					return null
			var oldValue: Variant = ruleTable.valueRules.get_(JS.getp(subformat, "id"))
			if JS.seq(oldValue, value):
				if not (noWarn):
					JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" is redundant with existing rule \"" + JS.string(JS.getp(subformat, "id")) + "=" + value + "\"" + ruleTable.blame(JS.getp(subformat, "id")) + "."), "Error"))
					return null
			elif repealAndReplace:
				if (oldValue == null):
					if ((JS.getp(subformat, "mutuallyExclusiveWith")) and (ruleTable.valueRules.has(JS.getp(subformat, "mutuallyExclusiveWith")))):
						if JS.truthy(JS.getp(self.dex.formats.get_(JS.getp(subformat, "mutuallyExclusiveWith")), "ruleset").size()):
							JS.throw_error(JS.error("This format does not support \"!!\"", "Error"))
							return null
						ruleTable.valueRules.delete(JS.getp(subformat, "mutuallyExclusiveWith"))
						JS.call_method(ruleTable, "delete", [JS.getp(subformat, "mutuallyExclusiveWith")])
					else:
						JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" is not replacing anything (it should not have \"!!\")"), "Error"))
						return null
			else:
				if (not (oldValue == null)):
					JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" conflicts with \"" + JS.string(JS.getp(subformat, "id")) + "=" + oldValue + "\"" + ruleTable.blame(JS.getp(subformat, "id")) + " (Use \"!! " + ruleSpec_2 + "\" to override \"" + JS.string(JS.getp(subformat, "id")) + "=" + oldValue + "\".)"), "Error"))
					return null
				if ((JS.getp(subformat, "mutuallyExclusiveWith")) and (ruleTable.valueRules.has(JS.getp(subformat, "mutuallyExclusiveWith")))):
					var oldRule: Variant = ("\"" + JS.getp(subformat, "mutuallyExclusiveWith") + "=" + ruleTable.valueRules.get_(JS.getp(subformat, "mutuallyExclusiveWith")) + "\"")
					JS.throw_error(JS.error(("Format can't simultaneously have \"" + ruleSpec_2 + "\" and " + oldRule + ruleTable.blame(JS.getp(subformat, "mutuallyExclusiveWith")) + " (Use \"!! " + ruleSpec_2 + "\" to override " + oldRule + ".)"), "Error"))
					return null
			ruleTable.valueRules.set_(JS.getp(subformat, "id"), value)
		else:
			if (not (value == null)):
				JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" should not have a value (no equals sign)"), "Error"))
				return null
			if repealAndReplace:
				JS.throw_error(JS.error("\"!!\" is not supported for this rule", "Error"))
				return null
			if ((((JS.call_method(ruleTable, "has", [JS.getp(subformat, "id")])) and (not (repealAndReplace)))) and (not (noWarn))):
				var _t18: Variant = JS.call_method(ruleTable, "get", [JS.getp(subformat, "id")])
				JS.throw_error(JS.error(("Rule \"" + ruleSpec_2 + "\" in \"" + JS.getp(format, "name") + "\" already exists in \"" + (_t18 if (_t18) else JS.getp(format, "name")) + "\""), "Error"))
				return null
		JS.call_method(ruleTable, "set", [JS.getp(subformat, "id"), ""])
		if (depth > 16):
			JS.throw_error(JS.error(("Excessive ruleTable recursion in " + JS.getp(format, "name") + ": " + ruleSpec_2 + " of " + JS.join(JS.getp(format, "ruleset"), ",")), "Error"))
			return null
		var subRuleTable: Variant = self.getRuleTable(subformat, (depth + 1), repeals)
		var _it19: Variant = JS.iter(subRuleTable)
		var _i20: Variant = 0
		while _i20 < _it19.size():
			var _t21: Variant = _it19[_i20]
			var ruleid: Variant = JS.getp(_t21, 0)
			var sourceFormat: Variant = JS.getp(_t21, 1)
			_i20 += 1
			if (null if JS.nullish(repeals) else repeals.has(ruleid)):
				continue
			if ((JS.truthy(skipPokemonBans)) and ("+*-".contains(JS.char_at(ruleid, 0)))):
				if self.isPokemonRule(ruleid):
					hasPokemonBans = true
					continue
			var newValue: Variant = subRuleTable.valueRules.get_(ruleid)
			var oldValue_2: Variant = ruleTable.valueRules.get_(ruleid)
			if (not (newValue == null)):
				var subSubFormat: Variant = self.get_(ruleid)
				if ((JS.getp(subSubFormat, "mutuallyExclusiveWith")) and (ruleTable.valueRules.has(JS.getp(subSubFormat, "mutuallyExclusiveWith")))):
					JS.throw_error(JS.error(("Rule \"" + ruleid + "=" + newValue + "\" from " + JS.getp(subformat, "name") + subRuleTable.blame(ruleid) + " conflicts with \"" + JS.getp(subSubFormat, "mutuallyExclusiveWith") + "=" + ruleTable.valueRules.get_(JS.getp(subSubFormat, "mutuallyExclusiveWith")) + "\"" + ruleTable.blame(JS.getp(subSubFormat, "mutuallyExclusiveWith")) + " (Repeal one with ! before adding another)"), "Error"))
					return null
				if (not JS.seq(newValue, oldValue_2)):
					if (not (oldValue_2 == null)):
						JS.throw_error(JS.error(("Rule \"" + ruleid + "=" + newValue + "\" from " + JS.getp(subformat, "name") + subRuleTable.blame(ruleid) + " conflicts with \"" + ruleid + "=" + oldValue_2 + "\"" + ruleTable.blame(ruleid) + " (Repeal one with ! before adding another)"), "Error"))
						return null
					ruleTable.valueRules.set_(ruleid, newValue)
			JS.call_method(ruleTable, "set", [ruleid, (sourceFormat if (sourceFormat) else JS.getp(subformat, "name"))])
		var _it22: Variant = JS.iter(subRuleTable.complexBans.values())
		var _i23: Variant = 0
		while _i23 < _it22.size():
			var _t24: Variant = _it22[_i23]
			var subRule: Variant = JS.getp(_t24, 0)
			var source: Variant = JS.getp(_t24, 1)
			var limit: Variant = JS.getp(_t24, 2)
			var bans: Variant = JS.getp(_t24, 3)
			_i23 += 1
			ruleTable.addComplexBan(subRule, (source if (source) else JS.getp(subformat, "name")), limit, bans)
		var _it25: Variant = JS.iter(subRuleTable.complexTeamBans.values())
		var _i26: Variant = 0
		while _i26 < _it25.size():
			var _t27: Variant = _it25[_i26]
			var subRule_2: Variant = JS.getp(_t27, 0)
			var source_2: Variant = JS.getp(_t27, 1)
			var limit_2: Variant = JS.getp(_t27, 2)
			var bans_2: Variant = JS.getp(_t27, 3)
			_i26 += 1
			ruleTable.addComplexTeamBan(subRule_2, (source_2 if (source_2) else JS.getp(subformat, "name")), limit_2, bans_2)
		if JS.truthy(subRuleTable.checkCanLearn):
			if JS.truthy(ruleTable.checkCanLearn):
				JS.throw_error(JS.error((("\"" + JS.getp(format, "name") + "\" has conflicting move validation rules from ") + ("\"" + JS.getp(ruleTable.checkCanLearn, 1) + "\" and \"" + JS.getp(subRuleTable.checkCanLearn, 1) + "\"")), "Error"))
				return null
			ruleTable.checkCanLearn = subRuleTable.checkCanLearn
		if JS.truthy(subRuleTable.onChooseTeam):
			if JS.truthy(ruleTable.onChooseTeam):
				JS.throw_error(JS.error((("\"" + JS.getp(format, "name") + "\" has conflicting team selection rules from ") + ("\"" + JS.getp(ruleTable.onChooseTeam, 1) + "\" and \"" + JS.getp(subRuleTable.onChooseTeam, 1) + "\"")), "Error"))
				return null
			ruleTable.onChooseTeam = subRuleTable.onChooseTeam
	if ((not (hasPokemonBans)) and (warnForNoPokemonBans)):
		JS.throw_error(JS.error("\"+All Pokemon\" rule has no effect (no species are banned by default, and it does not override obtainability rules)", "Error"))
		return null
	ruleTable.getTagRules()
	ruleTable.resolveNumbers(format, self.dex)
	var canMegaEvo: Variant = (((((JS.to_num(self.dex.gen) >= 6)) or (JS.call_method(ruleTable, "has", ["+tag:future"])))) and ((((JS.to_num(self.dex.gen) <= 7)) or (JS.call_method(ruleTable, "has", ["+tag:past"])))))
	if ((((((JS.call_method(ruleTable, "has", ["obtainableformes"])) and (canMegaEvo))) and (ruleTable.isBannedSpecies(self.dex.species.get_("rayquazamega"))))) and (not (ruleTable.isBannedSpecies(self.dex.species.get_("rayquaza"))))):
		JS.call_method(ruleTable, "set", ["megarayquazaclause", ""])
	var _it28: Variant = JS.iter(JS.call_method(ruleTable, "keys", []))
	var _i29: Variant = 0
	while _i29 < _it28.size():
		var rule_2: Variant = _it28[_i29]
		_i29 += 1
		if "+*-!".contains(JS.char_at(rule_2, 0)):
			continue
		var subFormat: Variant = self.dex.formats.get_(rule_2)
		if JS.getp(subFormat, "exists"):
			var value_2: Variant = (null if JS.nullish(JS.getp(subFormat, "onValidateRule")) else JS.call_fn(JS.getp(subFormat, "onValidateRule"), {"format": format, "ruleTable": ruleTable, "dex": self.dex}, [ruleTable.valueRules.get_(rule_2)]))
			if (JS.type_of(value_2) == "string"):
				ruleTable.valueRules.set_(JS.getp(subFormat, "id"), value_2)
	if not (JS.truthy(repeals)):
		JS.setp(format, "ruleTable", ruleTable)
	return ruleTable

func validateRule(rule: Variant = null, format: Variant = null) -> Variant:
	if format == null:
		format = JS.NULL
	if (not JS.seq(rule, rule.strip_edges())):
		JS.throw_error(JS.error(("Rule \"" + rule + "\" should be trimmed"), "Error"))
		return null
	var _sw1: Variant = JS.char_at(rule, 0)
	if JS.seq(_sw1, "-") or JS.seq(_sw1, "*") or JS.seq(_sw1, "+"):
		var numericRule: Variant = self.validateNumericRule(rule)
		if numericRule:
			return numericRule
		if ((JS.str_slice(rule, 1).contains(">")) or (JS.str_slice(rule, 1).contains("+"))):
			var buf: Variant = JS.str_slice(rule, 1)
			var gtIndex: Variant = buf.rfind(">")
			var limit: Variant = (INF if rule.begins_with("+") else 0)
			if (((gtIndex >= 0)) and (JS.regex("^[0-9]+$", "").test(JS.str_slice(buf, (gtIndex + 1)).strip_edges()))):
				if JS.seq(limit, 0):
					limit = JS.parse_int(JS.str_slice(buf, (gtIndex + 1)))
				buf = JS.str_slice(buf, 0, gtIndex)
			var checkTeam: Variant = buf.contains("++")
			var _f2: Variant = func(v: Variant = null) -> Variant:
				return v.strip_edges()
			var banNames: Variant = JS.map(JS.split(buf, ("++" if checkTeam else "+")), _f2)
			if ((JS.seq(banNames.size(), 1)) and ((limit > 0))):
				checkTeam = true
			var innerRule: Variant = JS.join(banNames, (" ++ " if checkTeam else " + "))
			var _f3: Variant = func(v_2: Variant = null) -> Variant:
				return self.validateBanRule(v_2)
			var bans: Variant = JS.map(banNames, _f3)
			if checkTeam:
				return ["complexTeamBan", innerRule, "", limit, bans]
			if (((bans.size() > 1)) or ((limit > 0))):
				return ["complexBan", innerRule, "", limit, bans]
			JS.throw_error(JS.error(("Confusing rule " + rule), "Error"))
			return null
		return (JS.char_at(rule, 0) + self.validateBanRule(JS.str_slice(rule, 1)))
	else:
		var _t4: Variant = JS.split(rule, "=")
		var ruleName: Variant = JS.getp(_t4, 0)
		var value: Variant = JS.getp(_t4, 1)
		var id: Variant = PSDexDataMod.toID(ruleName)
		var ruleset: Variant = self.dex.formats.get_(id)
		if not (JS.getp(ruleset, "exists")):
			JS.throw_error(JS.error(("Unrecognized rule \"" + rule + "\""), "Error"))
			return null
		if (JS.type_of(value) == "string"):
			id = (id + "=" + value.strip_edges())
		if rule.begins_with("^!"):
			return ("^!" + id)
		if rule.begins_with("^"):
			return ("^" + id)
		if rule.begins_with("!!"):
			return ("!!" + id)
		if rule.begins_with("!"):
			return ("!" + id)
		return id

func validTag(tagid: Variant = null) -> Variant:
	var _t1: Variant = JS.call_method(PSTags.Tags, "hasOwnProperty", [tagid])
	var tag: Variant = (JS.getp(PSTags.Tags, tagid) if (_t1) else _t1)
	if not (JS.truthy(tag)):
		return false
	return (not not (((((JS.truthy(JS.getp(tag, "speciesFilter"))) or (JS.truthy(JS.getp(tag, "moveFilter"))))) or (JS.truthy(JS.getp(tag, "genericFilter"))))))

func validateNumericRule(rule: Variant = null) -> Variant:
	var sign_: Variant = JS.char_at(rule, 0)
	var match_: Variant = JS.regex("^(.*?)(<=|>=|=|<|>)\\s*(-?(?:\\d+(?:\\.\\d*)?|\\.\\d+))$", "").exec(JS.str_slice(rule, 1).strip_edges())
	if not (JS.truthy(match_)):
		return JS.NULL
	var tagName: Variant = JS.getp(match_, 1).strip_edges()
	if tagName.begins_with("tag:"):
		tagName = JS.str_slice(tagName, 4)
	if tagName.contains(":"):
		return JS.NULL
	var tagid: Variant = PSDexDataMod.toID(tagName)
	var _t1: Variant = JS.call_method(PSTags.Tags, "hasOwnProperty", [tagid])
	var tag: Variant = (JS.getp(PSTags.Tags, tagid) if (_t1) else _t1)
	if ((not (JS.truthy(tag))) or (not (((((JS.truthy(JS.getp(tag, "speciesNumCol"))) or (JS.truthy(JS.getp(tag, "moveNumCol"))))) or (JS.truthy(JS.getp(tag, "genericNumCol"))))))):
		return JS.NULL
	return (sign_ + "numtag:" + JS.string(tagid) + JS.getp(match_, 2) + JS.string(JS.to_num(JS.getp(match_, 3))))

func validateBanRule(rule: Variant = null) -> Variant:
	var numericRule: Variant = self.validateNumericRule(("-" + rule))
	if numericRule:
		return JS.str_slice(numericRule, 1)
	var id: Variant = PSDexDataMod.toID(rule)
	if JS.seq(id, "unreleased"):
		return "unreleased"
	if JS.seq(id, "nonexistent"):
		return "nonexistent"
	var matches: Variant = []
	var matchTypes: Variant = ["pokemon", "move", "ability", "item", "type", "teratype", "nature", "tag"]
	var _it1: Variant = matchTypes
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var matchType: Variant = _it1[_i2]
		_i2 += 1
		if rule.begins_with((matchType + ":")):
			matchTypes = [matchType]
			id = JS.call_method(id, "slice", [JS.getp(matchType, "length")])
			break
	var ruleid: Variant = id
	var _t3: Variant = self.dex.getAlias(id)
	id = (_t3 if JS.truthy(_t3) else id)
	var _it4: Variant = matchTypes
	var _i5: Variant = 0
	while _i5 < _it4.size():
		var matchType_2: Variant = _it4[_i5]
		_i5 += 1
		if (((matchType_2 == "item")) and (JS.seq(ruleid, "noitem"))):
			return "item:noitem"
		var table: Variant = null
		var _sw6: Variant = matchType_2
		if JS.seq(_sw6, "pokemon"):
			table = JS.getp(self.dex.data, "Pokedex")
		elif JS.seq(_sw6, "move"):
			table = JS.getp(self.dex.data, "Moves")
		elif JS.seq(_sw6, "item"):
			table = JS.getp(self.dex.data, "Items")
		elif JS.seq(_sw6, "ability"):
			table = JS.getp(self.dex.data, "Abilities")
		elif JS.seq(_sw6, "type"):
			table = JS.getp(self.dex.data, "TypeChart")
		elif JS.seq(_sw6, "teratype"):
			table = JS.getp(self.dex.data, "TypeChart")
		elif JS.seq(_sw6, "nature"):
			table = JS.getp(self.dex.data, "Natures")
		elif JS.seq(_sw6, "tag"):
			var validTags: Variant = ["allpokemon", "allitems", "allmoves", "allabilities", "allnatures"]
			if ((JS.includes(validTags, ruleid)) or (self.validTag(ruleid))):
				matches.append(("tag:" + JS.string(ruleid)))
			elif self.validTag(id):
				matches.append(("tag:" + JS.string(id)))
			continue
		else:
			JS.throw_error(JS.error("Unrecognized match type.", "Error"))
			return null
		if JS.call_method(table, "hasOwnProperty", [id]):
			if (matchType_2 == "pokemon"):
				var species: Variant = JS.getp(table, id)
				if ((((JS.truthy(JS.getp(species, "otherFormes"))) or (JS.truthy(JS.getp(species, "cosmeticFormes"))))) and (JS.seq(ruleid, id))):
					matches.append(("basepokemon:" + JS.string(id)))
					continue
			matches.append(((matchType_2 + ":") + JS.string(id)))
		elif (((matchType_2 == "pokemon")) and (JS.call_method(id, "endsWith", ["base"]))):
			id = JS.call_method(id, "slice", [0, -4])
			if JS.call_method(table, "hasOwnProperty", [id]):
				matches.append(("pokemon:" + JS.string(id)))
	if (matches.size() > 1):
		JS.throw_error(JS.error((("More than one thing matches \"" + rule + "\"; please specify one of: ") + JS.join(matches, ", ")), "Error"))
		return null
	if (matches.size() < 1):
		JS.throw_error(JS.error(("Nothing matches \"" + rule + "\""), "Error"))
		return null
	return JS.getp(matches, 0)
