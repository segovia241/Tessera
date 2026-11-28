class_name PSRuleTable
extends JSMap
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var complexBans: Variant = null
var complexTeamBans: Variant = null
var checkCanLearn: Variant = null
var onChooseTeam: Variant = null
var timer: Variant = null
var tagRules: Variant = null
var valueRules: Variant = null
var minTeamSize: Variant = null
var maxTeamSize: Variant = null
var pickedTeamSize: Variant = null
var maxTotalLevel: Variant = null
var maxMoveCount: Variant = null
var minSourceGen: Variant = null
var minLevel: Variant = null
var maxLevel: Variant = null
var defaultLevel: Variant = null
var adjustLevel: Variant = null
var adjustLevelDown: Variant = null
var evLimit: Variant = null
const _CTOR_FIELDS_PSRuleTable: Dictionary = {"checkCanLearn": true, "complexBans": true, "complexTeamBans": true, "onChooseTeam": true, "tagRules": true, "timer": true, "valueRules": true}

func _init() -> void:
	if PSObject._skip_init:
		return
	super()
	self.complexBans = JSMap.new()
	self.complexTeamBans = JSMap.new()
	self.checkCanLearn = JS.NULL
	self.onChooseTeam = JS.NULL
	self.timer = JS.NULL
	self.tagRules = []
	self.valueRules = JSMap.new()

func isBanned(thing: Variant = null) -> Variant:
	if JS.call_method(self, "has", [("+" + thing)]):
		return false
	return JS.call_method(self, "has", [("-" + thing)])

func isBannedSpecies(species: Variant = null, baseSpecies: Variant = null) -> Variant:
	if JS.call_method(self, "has", [("+pokemon:" + JS.string(JS.getp(species, "id")))]):
		return false
	if JS.call_method(self, "has", [("-pokemon:" + JS.string(JS.getp(species, "id")))]):
		return true
	if JS.call_method(self, "has", [("-basepokemon:" + JS.string(PSDexDataMod.toID(JS.getp(species, "baseSpecies"))))]):
		return true
	if JS.call_method(self, "has", [("+basepokemon:" + JS.string(PSDexDataMod.toID(JS.getp(species, "baseSpecies"))))]):
		if ((not (baseSpecies)) or (JS.seq(JS.getp(baseSpecies, "isNonstandard"), JS.getp(species, "isNonstandard")))):
			return false
	var _t1: Variant = JS.call_method(JS.getp(PSTags.Tags, "nonexistent"), "genericFilter", [species])
	var nonexistentCheck: Variant = (self.check("nonexistent") if (_t1) else _t1)
	var _it2: Variant = self.tagRules
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var _t4: Variant = _it2[_i3]
		var type: Variant = JS.getp(_t4, 0)
		var match_: Variant = JS.getp(_t4, 1)
		_i3 += 1
		if (type == "*"):
			continue
		if not (self.matchesTagRule(match_, species)):
			continue
		var existenceTag: Variant = (((JS.type_of(match_) == "string")) and (JS.includes(PSDexFormatsMod.EXISTENCE_TAGS, match_)))
		if (type == "+"):
			if ((not (existenceTag)) and (nonexistentCheck)):
				continue
			return false
		return true
	if nonexistentCheck:
		return true
	return JS.call_method(self, "has", ["-tag:allpokemon"])

func isRestricted(thing: Variant = null) -> Variant:
	if JS.call_method(self, "has", [("+" + thing)]):
		return false
	return JS.call_method(self, "has", [("*" + thing)])

func isRestrictedSpecies(species: Variant = null) -> Variant:
	if JS.call_method(self, "has", [("+pokemon:" + JS.string(JS.getp(species, "id")))]):
		return false
	if JS.call_method(self, "has", [("*pokemon:" + JS.string(JS.getp(species, "id")))]):
		return true
	if JS.call_method(self, "has", [("+basepokemon:" + JS.string(PSDexDataMod.toID(JS.getp(species, "baseSpecies"))))]):
		return false
	if JS.call_method(self, "has", [("*basepokemon:" + JS.string(PSDexDataMod.toID(JS.getp(species, "baseSpecies"))))]):
		return true
	var _it1: Variant = self.tagRules
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var type: Variant = JS.getp(_t3, 0)
		var match_: Variant = JS.getp(_t3, 1)
		_i2 += 1
		if (((not (type == "*"))) and ((not (type == "+")))):
			continue
		if not (self.matchesTagRule(match_, species)):
			continue
		return (type == "*")
	return JS.call_method(self, "has", ["*tag:allpokemon"])

func getTagRules() -> Variant:
	var tagRules: Variant = []
	var _it1: Variant = JS.iter(JS.call_method(self, "keys", []))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var ruleid: Variant = _it1[_i2]
		_i2 += 1
		var tagRule: Variant = PSRuleTable.parseTagRule(ruleid)
		if JS.truthy(tagRule):
			tagRules.append(tagRule)
	self.tagRules = JS.call_method(tagRules, "reverse", [])
	return self.tagRules

func getNumericTagValue(_p1: Variant = null, thing: Variant = null) -> Variant:
	var tagid: Variant = JS.getp(_p1, 0)
	var tag: Variant = JS.getp(PSTags.Tags, tagid)
	var _sw2: Variant = JS.getp(thing, "effectType")
	if JS.seq(_sw2, "Pokemon"):
		var _t3: Variant = ((JS.getp(tag, "speciesNumCol") if JS.truthy(JS.getp(tag, "speciesNumCol")) else JS.getp(tag, "genericNumCol")))
		var _t5: Variant = null
		if not JS.nullish(_t3):
			var _t4: Variant = (JS.getp(tag, "speciesNumCol") if JS.truthy(JS.getp(tag, "speciesNumCol")) else JS.getp(tag, "genericNumCol"))
			_t5 = JS.invoke(_t4, [thing])
		return _t5
	elif JS.seq(_sw2, "Move"):
		var _t6: Variant = ((JS.getp(tag, "moveNumCol") if JS.truthy(JS.getp(tag, "moveNumCol")) else JS.getp(tag, "genericNumCol")))
		var _t8: Variant = null
		if not JS.nullish(_t6):
			var _t7: Variant = (JS.getp(tag, "moveNumCol") if JS.truthy(JS.getp(tag, "moveNumCol")) else JS.getp(tag, "genericNumCol"))
			_t8 = JS.invoke(_t7, [thing])
		return _t8
	elif JS.seq(_sw2, "Item") or JS.seq(_sw2, "Ability"):
		return (null if JS.nullish(JS.getp(tag, "genericNumCol")) else JS.call_method(tag, "genericNumCol", [thing]))
	else:
		return null

func matchesTagRule(match_: Variant = null, thing: Variant = null) -> Variant:
	if (JS.type_of(match_) == "string"):
		var tag: Variant = JS.getp(PSTags.Tags, match_)
		if not (JS.truthy(tag)):
			return false
		var _sw1: Variant = JS.getp(thing, "effectType")
		if JS.seq(_sw1, "Pokemon"):
			var _t2: Variant = ((JS.getp(tag, "speciesFilter") if JS.truthy(JS.getp(tag, "speciesFilter")) else JS.getp(tag, "genericFilter")))
			var _t4: Variant = null
			if not JS.nullish(_t2):
				var _t3: Variant = (JS.getp(tag, "speciesFilter") if JS.truthy(JS.getp(tag, "speciesFilter")) else JS.getp(tag, "genericFilter"))
				_t4 = JS.invoke(_t3, [thing])
			return (not not (_t4))
		elif JS.seq(_sw1, "Move"):
			var _t5: Variant = ((JS.getp(tag, "moveFilter") if JS.truthy(JS.getp(tag, "moveFilter")) else JS.getp(tag, "genericFilter")))
			var _t7: Variant = null
			if not JS.nullish(_t5):
				var _t6: Variant = (JS.getp(tag, "moveFilter") if JS.truthy(JS.getp(tag, "moveFilter")) else JS.getp(tag, "genericFilter"))
				_t7 = JS.invoke(_t6, [thing])
			return (not not (_t7))
		elif JS.seq(_sw1, "Item") or JS.seq(_sw1, "Ability"):
			return (not not ((null if JS.nullish(JS.getp(tag, "genericFilter")) else JS.call_method(tag, "genericFilter", [thing]))))
		else:
			return false
	var value: Variant = self.getNumericTagValue(match_, thing)
	if (value == null):
		return false
	var _sw8: Variant = JS.getp(match_, 1)
	if JS.seq(_sw8, "<"):
		return (value < JS.to_num(JS.getp(match_, 2)))
	elif JS.seq(_sw8, "<="):
		return (value <= JS.to_num(JS.getp(match_, 2)))
	elif JS.seq(_sw8, "="):
		return JS.seq(value, JS.getp(match_, 2))
	elif JS.seq(_sw8, ">="):
		return (value >= JS.to_num(JS.getp(match_, 2)))
	elif JS.seq(_sw8, ">"):
		return (value > JS.to_num(JS.getp(match_, 2)))
	return null

func describeTagRule(match_: Variant = null) -> Variant:
	if (JS.type_of(match_) == "string"):
		return ("is tagged " + JS.getp(JS.getp(PSTags.Tags, match_), "name"))
	return ("has " + JS.getp(JS.getp(PSTags.Tags, JS.getp(match_, 0)), "name") + " " + JS.getp(match_, 1) + " " + JS.string(JS.getp(match_, 2)))

static func parseTagRule(ruleid: Variant = null) -> Variant:
	var type: Variant = JS.char_at(ruleid, 0)
	if (((((not (type == "+"))) and ((not (type == "*"))))) and ((not (type == "-")))):
		return JS.NULL
	var id: Variant = JS.str_slice(ruleid, 1)
	if (id == "nonexistent"):
		return [type, "nonexistent"]
	var tagMatch: Variant = JS.regex("^tag:(.+)", "").exec(id)
	if JS.truthy(tagMatch):
		var tagid: Variant = JS.getp(tagMatch, 1)
		if ((((((((JS.seq(tagid, "allpokemon")) or (JS.seq(tagid, "allitems")))) or (JS.seq(tagid, "allmoves")))) or (JS.seq(tagid, "allabilities")))) or (JS.seq(tagid, "allnatures"))):
			return JS.NULL
		return [type, tagid]
	var numTagMatch: Variant = JS.regex("^numtag:([a-z0-9]+)(<=|>=|=|<|>)(-?(?:\\d+(?:\\.\\d*)?|\\.\\d+))$", "").exec(id)
	if not (JS.truthy(numTagMatch)):
		return JS.NULL
	return [type, [JS.getp(numTagMatch, 1), JS.getp(numTagMatch, 2), JS.to_num(JS.getp(numTagMatch, 3))]]

func check(thing: Variant = null, setHas: Variant = null) -> Variant:
	if setHas == null:
		setHas = JS.NULL
	if JS.call_method(self, "has", [("+" + thing)]):
		return ""
	if JS.truthy(setHas):
		JS.setp(setHas, thing, true)
	return self.getReason(("-" + thing))

func getReason(key: Variant = null) -> Variant:
	var source: Variant = JS.call_method(self, "get", [key])
	if (source == null):
		return JS.NULL
	if (((key == "-nonexistent")) or (key.begins_with("obtainable"))):
		return "not obtainable"
	return (("banned by " + source) if source else "banned")

func blame(key: Variant = null) -> Variant:
	var source: Variant = JS.call_method(self, "get", [key])
	return ((" from " + source) if source else "")

func addComplexBan(rule: Variant = null, source: Variant = null, limit: Variant = null, bans: Variant = null) -> Variant:
	var ruleId: Variant = PSDexDataMod.toID(rule)
	var _t1: Variant = self.complexBans.get_(ruleId)
	if JS.seq((null if JS.nullish(_t1) else JS.getp(_t1, 2)), INF):
		return null
	self.complexBans.set_(ruleId, [rule, source, limit, bans])
	return null

func addComplexTeamBan(rule: Variant = null, source: Variant = null, limit: Variant = null, bans: Variant = null) -> Variant:
	var ruleId: Variant = PSDexDataMod.toID(rule)
	var _t1: Variant = self.complexTeamBans.get_(ruleId)
	if JS.seq((null if JS.nullish(_t1) else JS.getp(_t1, 2)), INF):
		return null
	self.complexTeamBans.set_(ruleId, [rule, source, limit, bans])
	return null

func resolveNumbers(format: Variant = null, dex: Variant = null) -> Variant:
	var gameTypeMinTeamSize: Variant = (3 if JS.includes(["triples", "rotation"], JS.getp(format, "gameType")) else (2 if (JS.getp(format, "gameType") == "doubles") else 1))
	var _t1: Variant = JS.to_num(self.valueRules.get_("minteamsize"))
	self.minTeamSize = (_t1 if JS.truthy(_t1) else 0)
	var _t2: Variant = JS.to_num(self.valueRules.get_("maxteamsize"))
	self.maxTeamSize = (_t2 if JS.truthy(_t2) else 6)
	var _t3: Variant = JS.to_num(self.valueRules.get_("pickedteamsize"))
	self.pickedTeamSize = (_t3 if JS.truthy(_t3) else JS.NULL)
	var _t4: Variant = JS.to_num(self.valueRules.get_("maxtotallevel"))
	self.maxTotalLevel = (_t4 if JS.truthy(_t4) else JS.NULL)
	var _t5: Variant = JS.to_num(self.valueRules.get_("maxmovecount"))
	self.maxMoveCount = (_t5 if JS.truthy(_t5) else 4)
	self.minSourceGen = JS.to_num(self.valueRules.get_("minsourcegen"))
	var _t6: Variant = JS.to_num(self.valueRules.get_("minlevel"))
	self.minLevel = (_t6 if JS.truthy(_t6) else 1)
	var _t7: Variant = JS.to_num(self.valueRules.get_("maxlevel"))
	self.maxLevel = (_t7 if JS.truthy(_t7) else 100)
	var _t8: Variant = JS.to_num(self.valueRules.get_("defaultlevel"))
	self.defaultLevel = (_t8 if JS.truthy(_t8) else 0)
	var _t9: Variant = JS.to_num(self.valueRules.get_("adjustlevel"))
	self.adjustLevel = (_t9 if JS.truthy(_t9) else JS.NULL)
	var _t10: Variant = JS.to_num(self.valueRules.get_("adjustleveldown"))
	self.adjustLevelDown = (_t10 if JS.truthy(_t10) else JS.NULL)
	self.evLimit = JS.to_num(self.valueRules.get_("evlimit"))
	if JS.is_nan_(self.evLimit):
		self.evLimit = JS.NULL
	if not (JS.truthy(self.minSourceGen)):
		if (((((JS.to_num(dex.gen) >= 9)) and (JS.call_method(self, "has", ["obtainable"])))) and (not (JS.call_method(self, "has", ["natdexmod"])))):
			self.minSourceGen = dex.gen
		else:
			self.minSourceGen = 1
	var timer: Variant = {}
	if self.valueRules.has("timerstarting"):
		JS.setp(timer, "starting", JS.to_num(self.valueRules.get_("timerstarting")))
	if JS.call_method(self, "has", ["dctimer"]):
		JS.setp(timer, "dcTimer", true)
	if JS.call_method(self, "has", ["dctimerbank"]):
		JS.setp(timer, "dcTimer", true)
	if self.valueRules.has("timergrace"):
		JS.setp(timer, "grace", JS.to_num(self.valueRules.get_("timergrace")))
	if self.valueRules.has("timeraddperturn"):
		JS.setp(timer, "addPerTurn", JS.to_num(self.valueRules.get_("timeraddperturn")))
	if self.valueRules.has("timermaxperturn"):
		JS.setp(timer, "maxPerTurn", JS.to_num(self.valueRules.get_("timermaxperturn")))
	if self.valueRules.has("timermaxfirstturn"):
		JS.setp(timer, "maxFirstTurn", JS.to_num(self.valueRules.get_("timermaxfirstturn")))
	if JS.call_method(self, "has", ["timeoutautochoose"]):
		JS.setp(timer, "timeoutAutoChoose", true)
	if JS.call_method(self, "has", ["timeraccelerate"]):
		JS.setp(timer, "accelerate", true)
	if JS.truthy(JS.keys(timer).size()):
		self.timer = [timer, JS.getp(format, "name")]
	if JS.seq(self.valueRules.get_("pickedteamsize"), "Auto"):
		self.pickedTeamSize = ((4 if JS.includes(["doubles", "rotation"], JS.getp(format, "gameType")) else (6 if (JS.getp(format, "gameType") == "triples") else 3)))
	if JS.seq(self.valueRules.get_("evlimit"), "Auto"):
		self.evLimit = (510 if (JS.to_num(dex.gen) > 2) else JS.NULL)
		if (JS.getp(format, "mod") == "gen7letsgo"):
			self.evLimit = (0 if JS.call_method(self, "has", ["lgpenormalrules"]) else JS.NULL)
		if JS.getp(format, "mod").begins_with("champions"):
			self.evLimit = 66
	if (JS.to_num(self.maxTeamSize) > 24):
		JS.throw_error(JS.error(("Max team size " + JS.string(self.maxTeamSize) + self.blame("maxteamsize") + " is unsupported (we only support up to 24)."), "Error"))
		return null
	if (JS.to_num(self.maxLevel) > 99999):
		JS.throw_error(JS.error(("Max level " + JS.string(self.maxLevel) + self.blame("maxlevel") + " is unsupported (we only support up to 99999)"), "Error"))
		return null
	if (JS.to_num(self.maxMoveCount) > 24):
		JS.throw_error(JS.error(("Max move count " + JS.string(self.maxMoveCount) + self.blame("maxmovecount") + " is unsupported (we only support up to 24)"), "Error"))
		return null
	if not (JS.truthy(self.defaultLevel)):
		var maxTeamSize: Variant = (self.pickedTeamSize if JS.truthy(self.pickedTeamSize) else self.maxTeamSize)
		if ((((JS.truthy(self.maxTotalLevel)) and ((JS.to_num(self.maxLevel) > 100)))) and (((self.maxLevel * maxTeamSize) > JS.to_num(self.maxTotalLevel)))):
			self.defaultLevel = 100
		else:
			self.defaultLevel = self.maxLevel
	if ((JS.truthy(self.minTeamSize)) and ((JS.to_num(self.minTeamSize) < gameTypeMinTeamSize))):
		JS.throw_error(JS.error(("Min team size " + JS.string(self.minTeamSize) + self.blame("minteamsize") + " must be at least " + JS.string(gameTypeMinTeamSize) + " for a " + JS.getp(format, "gameType") + " game."), "Error"))
		return null
	if ((JS.truthy(self.pickedTeamSize)) and ((JS.to_num(self.pickedTeamSize) < gameTypeMinTeamSize))):
		JS.throw_error(JS.error(("Chosen team size " + JS.string(self.pickedTeamSize) + self.blame("pickedteamsize") + " must be at least " + JS.string(gameTypeMinTeamSize) + " for a " + JS.getp(format, "gameType") + " game."), "Error"))
		return null
	if ((((JS.truthy(self.minTeamSize)) and (JS.truthy(self.pickedTeamSize)))) and ((JS.to_num(self.minTeamSize) < JS.to_num(self.pickedTeamSize)))):
		JS.throw_error(JS.error(("Min team size " + JS.string(self.minTeamSize) + self.blame("minteamsize") + " is lower than chosen team size " + JS.string(self.pickedTeamSize) + self.blame("pickedteamsize") + "."), "Error"))
		return null
	if not (JS.truthy(self.minTeamSize)):
		self.minTeamSize = JS.max_(gameTypeMinTeamSize, (self.pickedTeamSize if JS.truthy(self.pickedTeamSize) else 0))
	if (JS.to_num(self.maxTeamSize) < gameTypeMinTeamSize):
		JS.throw_error(JS.error(("Max team size " + JS.string(self.maxTeamSize) + self.blame("maxteamsize") + " must be at least " + JS.string(gameTypeMinTeamSize) + " for a " + JS.getp(format, "gameType") + " game."), "Error"))
		return null
	if (JS.to_num(self.maxTeamSize) < JS.to_num(self.minTeamSize)):
		JS.throw_error(JS.error(("Max team size " + JS.string(self.maxTeamSize) + self.blame("maxteamsize") + " must be at least min team size " + JS.string(self.minTeamSize) + self.blame("minteamsize") + "."), "Error"))
		return null
	if (JS.to_num(self.minLevel) > JS.to_num(self.maxLevel)):
		JS.throw_error(JS.error(("Min level " + JS.string(self.minLevel) + self.blame("minlevel") + " should not be above max level " + JS.string(self.maxLevel) + self.blame("maxlevel") + "."), "Error"))
		return null
	if (JS.to_num(self.defaultLevel) > JS.to_num(self.maxLevel)):
		JS.throw_error(JS.error(("Default level " + JS.string(self.defaultLevel) + self.blame("defaultlevel") + " should not be above max level " + JS.string(self.maxLevel) + self.blame("maxlevel") + "."), "Error"))
		return null
	if (JS.to_num(self.defaultLevel) < JS.to_num(self.minLevel)):
		JS.throw_error(JS.error(("Default level " + JS.string(self.defaultLevel) + self.blame("defaultlevel") + " should not be below min level " + JS.string(self.minLevel) + self.blame("minlevel") + "."), "Error"))
		return null
	if ((JS.truthy(self.adjustLevelDown)) and ((JS.to_num(self.adjustLevelDown) >= JS.to_num(self.maxLevel)))):
		JS.throw_error(JS.error(("Adjust Level Down " + JS.string(self.adjustLevelDown) + self.blame("adjustleveldown") + " will have no effect because it's not below max level " + JS.string(self.maxLevel) + self.blame("maxlevel") + "."), "Error"))
		return null
	if ((JS.truthy(self.adjustLevel)) and (self.valueRules.has("minlevel"))):
		JS.throw_error(JS.error(("Min Level " + JS.string(self.minLevel) + self.blame("minlevel") + " will have no effect because you're using Adjust Level " + JS.string(self.adjustLevel) + self.blame("adjustlevel") + "."), "Error"))
		return null
	if ((JS.truthy(self.evLimit)) and ((JS.to_num(self.evLimit) >= 1512))):
		JS.throw_error(JS.error(("EV Limit " + JS.string(self.evLimit) + self.blame("evlimit") + " will have no effect because it's not lower than 1512, the maximum possible combination of 252 EVs in every stat (if you currently have an EV limit, use \"! EV Limit\" to remove the limit)."), "Error"))
		return null
	if ((JS.truthy(self.evLimit)) and ((JS.to_num(self.evLimit) < 0))):
		JS.throw_error(JS.error(("EV Limit " + JS.string(self.evLimit) + self.blame("evlimit") + " can't be less than 0 (you might have meant: \"! EV Limit\" to remove the limit, or \"EV Limit = 0\" to ban EVs)."), "Error"))
		return null
	if (((not (JS.getp(timer, "starting") == null))) and ((((JS.to_num(JS.getp(timer, "starting")) < 10)) or ((JS.to_num(JS.getp(timer, "starting")) > 1200))))):
		JS.throw_error(JS.error(("Timer starting value " + JS.string(JS.getp(timer, "starting")) + self.blame("timerstarting") + " must be between 10 and 1200 seconds."), "Error"))
		return null
	if ((JS.truthy(JS.getp(timer, "grace"))) and ((JS.to_num(JS.getp(timer, "grace")) > 300))):
		JS.throw_error(JS.error(("Timer grace value " + JS.string(JS.getp(timer, "grace")) + self.blame("timergrace") + " must be at most 300 seconds."), "Error"))
		return null
	if ((JS.truthy(JS.getp(timer, "addPerTurn"))) and ((JS.to_num(JS.getp(timer, "addPerTurn")) > 30))):
		JS.throw_error(JS.error(("Timer add per turn value " + JS.string(JS.getp(timer, "addPerTurn")) + self.blame("timeraddperturn") + " must be at most 30 seconds."), "Error"))
		return null
	if (((not (JS.getp(timer, "maxPerTurn") == null))) and ((((JS.to_num(JS.getp(timer, "maxPerTurn")) < 10)) or ((JS.to_num(JS.getp(timer, "maxPerTurn")) > 1200))))):
		JS.throw_error(JS.error(("Timer max per turn value " + JS.string(JS.getp(timer, "maxPerTurn")) + self.blame("timermaxperturn") + " must be between 10 and 1200 seconds."), "Error"))
		return null
	if (((not (JS.getp(timer, "maxFirstTurn") == null))) and ((((JS.to_num(JS.getp(timer, "maxFirstTurn")) < 10)) or ((JS.to_num(JS.getp(timer, "maxFirstTurn")) > 1200))))):
		JS.throw_error(JS.error(("Timer max first turn value " + JS.string(JS.getp(timer, "maxFirstTurn")) + self.blame("timermaxfirstturn") + " must be between 10 and 1200 seconds."), "Error"))
		return null
	return null

func hasComplexBans() -> Variant:
	return (((JS.to_num(self.complexBans.size) > 0)) or ((JS.to_num(self.complexTeamBans.size) > 0)))
