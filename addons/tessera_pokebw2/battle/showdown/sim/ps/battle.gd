class_name PSBattle
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var id: Variant = null
var debugMode: Variant = null
var forceRandomChance: Variant = null
var deserialized: Variant = null
var strictChoices: Variant = null
var format: Variant = null
var formatData: Variant = null
var gameType: Variant = null
var activePerHalf: Variant = null
var field: Variant = null
var sides: Variant = null
var prngSeed: Variant = null
var dex: Variant = null
var gen: Variant = null
var ruleTable: Variant = null
var prng: Variant = null
var rated: Variant = null
var reportExactHP: Variant = null
var reportPercentages: Variant = null
var supportCancel: Variant = null
var actions: Variant = null
var queue: Variant = null
var faintQueue: Variant = null
var log: Variant = null
var inputLog: Variant = null
var messageLog: Variant = null
var sentLogPos: Variant = null
var sentEnd: Variant = null
var sentRequests: Variant = null
var requestState: Variant = null
var turn: Variant = null
var midTurn: Variant = null
var started: Variant = null
var ended: Variant = null
var winner: Variant = null
var effect: Variant = null
var effectState: Variant = null
var event: Variant = null
var events: Variant = null
var eventDepth: Variant = null
var activeMove: Variant = null
var activePokemon: Variant = null
var activeTarget: Variant = null
var lastMove: Variant = null
var lastSuccessfulMoveThisTurn: Variant = null
var lastMoveLine: Variant = null
var lastDamage: Variant = null
var effectOrder: Variant = null
var quickClawRoll: Variant = null
var speedOrder: Variant = null
var teamGenerator: Variant = null
var hints: Variant = null
var NOT_FAIL: Variant = null
var HIT_SUBSTITUTE: Variant = null
var FAIL: Variant = null
var SILENT_FAIL: Variant = null
var send: Variant = null
var trunc: Variant = null
var clampIntRange: Variant = null
var toID: Variant = null
const _CTOR_FIELDS_PSBattle: Dictionary = {"FAIL": true, "HIT_SUBSTITUTE": true, "NOT_FAIL": true, "SILENT_FAIL": true, "actions": true, "activeMove": true, "activePerHalf": true, "activePokemon": true, "activeTarget": true, "clampIntRange": true, "debugMode": true, "deserialized": true, "dex": true, "effect": true, "effectOrder": true, "effectState": true, "ended": true, "event": true, "eventDepth": true, "events": true, "faintQueue": true, "field": true, "forceRandomChance": true, "format": true, "formatData": true, "gameType": true, "gen": true, "hints": true, "id": true, "inputLog": true, "lastDamage": true, "lastMove": true, "lastMoveLine": true, "lastSuccessfulMoveThisTurn": true, "log": true, "messageLog": true, "midTurn": true, "prng": true, "prngSeed": true, "queue": true, "quickClawRoll": true, "rated": true, "reportExactHP": true, "reportPercentages": true, "requestState": true, "ruleTable": true, "send": true, "sentEnd": true, "sentLogPos": true, "sentRequests": true, "sides": true, "speedOrder": true, "started": true, "strictChoices": true, "supportCancel": true, "teamGenerator": true, "toID": true, "trunc": true, "turn": true}
var p1: Variant:
	get:
		return _js_get_p1()
	set(value):
		pass
var p2: Variant:
	get:
		return _js_get_p2()
	set(value):
		pass
var p3: Variant:
	get:
		return _js_get_p3()
	set(value):
		pass
var p4: Variant:
	get:
		return _js_get_p4()
	set(value):
		pass

func _init(options: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.sentRequests = true
	self.toID = PSDexMod.toID
	self.log = []
	self.add("t:", JS.floor_(JS.div(Time.get_unix_time_from_system() * 1000.0, 1000)))
	var format: Variant = (JS.getp(options, "format") if (JS.getp(options, "format")) else PSDexMod.Dex.formats.get_(JS.getp(options, "formatid"), true))
	self.format = format
	self.dex = PSDexMod.Dex.forFormat(format)
	self.gen = self.dex.gen
	self.ruleTable = self.dex.formats.getRuleTable(format)
	self.trunc = Callable(self.dex, "trunc")
	self.clampIntRange = PSUtils.clampIntRange
	for _k1: Variant in JS.keys(JS.getp(self.dex.data, "Scripts")):
		var i: Variant = _k1
		var entry: Variant = JS.getp(JS.getp(self.dex.data, "Scripts"), i)
		if (JS.type_of(entry) == "function"):
			JS.setp((self), i, entry)
	if JS.truthy(JS.getp(format, "battle")):
		JS.assign(self, JS.getp(format, "battle"))
	self.id = ""
	self.debugMode = ((JS.getp(format, "debug")) or (not (not (JS.getp(options, "debug")))))
	self.forceRandomChance = (JS.getp(options, "forceRandomChance") if ((self.debugMode) and ((JS.type_of(JS.getp(options, "forceRandomChance")) == "boolean"))) else JS.NULL)
	self.deserialized = (not not (JS.getp(options, "deserialized")))
	self.strictChoices = (not not (JS.getp(options, "strictChoices")))
	self.formatData = self.initEffectState({"id": JS.getp(format, "id")})
	self.gameType = ((JS.getp(format, "gameType") if (JS.getp(format, "gameType")) else "singles"))
	self.field = PSField.new(self)
	self.sides = JS.fill(JS.new_array([JS.getp(format, "playerCount")]), JS.NULL)
	self.activePerHalf = (3 if (self.gameType == "triples") else (2 if (((JS.to_num(JS.getp(format, "playerCount")) > 2)) or ((self.gameType == "doubles"))) else 1))
	self.prng = (JS.getp(options, "prng") if JS.truthy(JS.getp(options, "prng")) else PSPRNG.new((JS.getp(options, "seed") if (JS.getp(options, "seed")) else null)))
	self.prngSeed = JS.getp(self.prng, "startingSeed")
	self.rated = (JS.getp(options, "rated") if (JS.getp(options, "rated")) else (not not (JS.getp(options, "rated"))))
	self.reportExactHP = (not not (JS.getp(format, "debug")))
	self.reportPercentages = false
	self.supportCancel = false
	self.queue = PSBattleQueue.new(self)
	self.actions = PSBattleActions.new(self)
	self.faintQueue = []
	self.inputLog = []
	self.messageLog = []
	self.sentLogPos = 0
	self.sentEnd = false
	self.requestState = ""
	self.turn = 0
	self.midTurn = false
	self.started = false
	self.ended = false
	self.effect = {"id": ""}
	self.effectState = self.initEffectState({"id": ""})
	self.event = {"id": ""}
	self.events = JS.NULL
	self.eventDepth = 0
	self.activeMove = JS.NULL
	self.activePokemon = JS.NULL
	self.activeTarget = JS.NULL
	self.lastMove = JS.NULL
	self.lastMoveLine = -1
	self.lastSuccessfulMoveThisTurn = JS.NULL
	self.lastDamage = 0
	self.effectOrder = 0
	self.quickClawRoll = false
	self.speedOrder = []
	var i_2: Variant = 0
	while (i_2 < (self.activePerHalf * 2)):
		self.speedOrder.append(i_2)
		i_2 = i_2 + 1
	self.teamGenerator = JS.NULL
	self.hints = JSSet.new()
	self.NOT_FAIL = ""
	self.HIT_SUBSTITUTE = 0
	self.FAIL = false
	self.SILENT_FAIL = JS.NULL
	var _f2: Variant = func() -> void:
		pass
	self.send = (JS.getp(options, "send") if JS.truthy(JS.getp(options, "send")) else (_f2))
	var inputOptions: Variant = {"formatid": JS.getp(options, "formatid"), "seed": self.prngSeed}
	if self.rated:
		JS.setp(inputOptions, "rated", self.rated)
	if (not (JS.type_of(PSBattleMod.__version) == "undefined")):
		if JS.truthy(JS.getp(PSBattleMod.__version, "head")):
			self.inputLog.append((">version " + JS.string(JS.getp(PSBattleMod.__version, "head"))))
		if JS.truthy(JS.getp(PSBattleMod.__version, "origin")):
			self.inputLog.append((">version-origin " + JS.string(JS.getp(PSBattleMod.__version, "origin"))))
	self.inputLog.append((">start " + JS.json_stringify(inputOptions)))
	self.add("gametype", self.gameType)
	var _it3: Variant = JS.iter(JS.call_method(self.ruleTable, "keys", []))
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var rule: Variant = _it3[_i4]
		_i4 += 1
		if "+*-!".contains(JS.char_at(rule, 0)):
			continue
		var subFormat: Variant = self.dex.formats.get_(rule)
		if JS.getp(subFormat, "exists"):
			var _f5: Variant = func(val: Variant = null) -> Variant:
				return ((val.begins_with("on")) and (not (JS.includes(["onBegin", "onTeamPreview", "onBattleStart", "onValidateRule", "onValidateTeam", "onChangeSet", "onValidateSet"], val))))
			var hasEventHandler: Variant = JS.some(JS.keys(subFormat), _f5)
			if hasEventHandler:
				self.field.addPseudoWeather(rule)
	var sides: Variant = ["p1", "p2", "p3", "p4"]
	var _it6: Variant = sides
	var _i7: Variant = 0
	while _i7 < _it6.size():
		var side: Variant = _it6[_i7]
		_i7 += 1
		if JS.truthy(JS.getp(options, side)):
			self.setPlayer(side, JS.getp(options, side))

func _js_get_p1() -> Variant:
	return JS.getp(self.sides, 0)

func _js_get_p2() -> Variant:
	return JS.getp(self.sides, 1)

func _js_get_p3() -> Variant:
	return JS.getp(self.sides, 2)

func _js_get_p4() -> Variant:
	return JS.getp(self.sides, 3)

func toString() -> Variant:
	if _dyn.has("toString"):
		return JS.call_fn(_dyn["toString"], self, [])
	return ("Battle: " + JS.string(self.format))

func random(m: Variant = null, n: Variant = null) -> Variant:
	if _dyn.has("random"):
		return JS.call_fn(_dyn["random"], self, [m, n])
	return JS.call_method(self.prng, "random", [m, n])

func randomChance(numerator: Variant = null, denominator: Variant = null) -> Variant:
	if _dyn.has("randomChance"):
		return JS.call_fn(_dyn["randomChance"], self, [numerator, denominator])
	if (not JS.is_null(self.forceRandomChance)):
		return self.forceRandomChance
	return JS.call_method(self.prng, "randomChance", [numerator, denominator])

func sample(items: Variant = null) -> Variant:
	if _dyn.has("sample"):
		return JS.call_fn(_dyn["sample"], self, [items])
	return JS.call_method(self.prng, "sample", [items])

func resetRNG(seed_: Variant = null) -> Variant:
	if _dyn.has("resetRNG"):
		return JS.call_fn(_dyn["resetRNG"], self, [seed_])
	if seed_ == null:
		seed_ = self.prngSeed
	self.prng = PSPRNG.new(seed_)
	self.add("message", "The battle's RNG was reset.")
	return null

func suppressingAbility(target: Variant = null) -> Variant:
	if _dyn.has("suppressingAbility"):
		return JS.call_fn(_dyn["suppressingAbility"], self, [target])
	var _t1: Variant = (((((not JS.seq(self.activePokemon, target))) or ((JS.to_num(self.gen) < 8)))) if ((null if JS.nullish(self.activePokemon) else self.activePokemon.isActive)) else (null if JS.nullish(self.activePokemon) else self.activePokemon.isActive))
	var _t2: Variant = ((null if JS.nullish(self.activeMove) else JS.getp(self.activeMove, "ignoreAbility")) if (_t1) else _t1)
	return ((not (null if JS.nullish(target) else target.hasItem("Ability Shield"))) if (_t2) else _t2)

func suppressingSecondaries() -> Variant:
	if _dyn.has("suppressingSecondaries"):
		return JS.call_fn(_dyn["suppressingSecondaries"], self, [])
	return ((null if JS.nullish(self.activePokemon) else self.activePokemon.hasAbility("sheerforce")) if ((null if JS.nullish(self.activeMove) else JS.getp(self.activeMove, "hasSheerForce"))) else (null if JS.nullish(self.activeMove) else JS.getp(self.activeMove, "hasSheerForce")))

func setActiveMove(move: Variant = null, pokemon: Variant = null, target: Variant = null) -> Variant:
	if _dyn.has("setActiveMove"):
		return JS.call_fn(_dyn["setActiveMove"], self, [move, pokemon, target])
	self.activeMove = (move if JS.truthy(move) else JS.NULL)
	self.activePokemon = (pokemon if (pokemon) else JS.NULL)
	var _t1: Variant = (target if (target) else pokemon)
	self.activeTarget = (_t1 if (_t1) else JS.NULL)
	return null

func clearActiveMove(failed: Variant = null) -> Variant:
	if _dyn.has("clearActiveMove"):
		return JS.call_fn(_dyn["clearActiveMove"], self, [failed])
	if JS.truthy(self.activeMove):
		if not (failed):
			self.lastMove = self.activeMove
		self.activeMove = JS.NULL
		self.activePokemon = JS.NULL
		self.activeTarget = JS.NULL
	return null

func updateSpeed() -> Variant:
	if _dyn.has("updateSpeed"):
		return JS.call_fn(_dyn["updateSpeed"], self, [])
	var _it1: Variant = self.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		pokemon.updateSpeed()
	return null

func comparePriority(a: Variant = null, b: Variant = null) -> Variant:
	if _dyn.has("comparePriority"):
		return JS.call_fn(_dyn["comparePriority"], self, [a, b])
	var _t1: Variant = (-((JS.to_num(((JS.getp(b, "order") if JS.truthy(JS.getp(b, "order")) else 4294967296))) - JS.to_num(((JS.getp(a, "order") if JS.truthy(JS.getp(a, "order")) else 4294967296))))))
	var _t2: Variant = (_t1 if JS.truthy(_t1) else ((JS.to_num(((JS.getp(b, "priority") if JS.truthy(JS.getp(b, "priority")) else 0))) - JS.to_num(((JS.getp(a, "priority") if JS.truthy(JS.getp(a, "priority")) else 0))))))
	var _t3: Variant = (_t2 if JS.truthy(_t2) else ((JS.to_num(((JS.getp(b, "speed") if JS.truthy(JS.getp(b, "speed")) else 0))) - JS.to_num(((JS.getp(a, "speed") if JS.truthy(JS.getp(a, "speed")) else 0))))))
	var _t4: Variant = (_t3 if JS.truthy(_t3) else (-((JS.to_num(((JS.getp(b, "subOrder") if JS.truthy(JS.getp(b, "subOrder")) else 0))) - JS.to_num(((JS.getp(a, "subOrder") if JS.truthy(JS.getp(a, "subOrder")) else 0)))))))
	var _t5: Variant = (_t4 if JS.truthy(_t4) else (-((JS.to_num(((JS.getp(b, "effectOrder") if JS.truthy(JS.getp(b, "effectOrder")) else 0))) - JS.to_num(((JS.getp(a, "effectOrder") if JS.truthy(JS.getp(a, "effectOrder")) else 0)))))))
	return (_t5 if JS.truthy(_t5) else 0)

static func compareRedirectOrder(a: Variant = null, b: Variant = null) -> Variant:
	var _t1: Variant = ((JS.to_num(((JS.getp(b, "priority") if JS.truthy(JS.getp(b, "priority")) else 0))) - JS.to_num(((JS.getp(a, "priority") if JS.truthy(JS.getp(a, "priority")) else 0)))))
	var _t2: Variant = (_t1 if JS.truthy(_t1) else ((JS.to_num(((JS.getp(b, "speed") if JS.truthy(JS.getp(b, "speed")) else 0))) - JS.to_num(((JS.getp(a, "speed") if JS.truthy(JS.getp(a, "speed")) else 0))))))
	var _t3: Variant = (_t2 if JS.truthy(_t2) else (((-((JS.to_num(JS.getp(JS.getp(JS.getp(b, "effectHolder"), "abilityState"), "effectOrder")) - JS.to_num(JS.getp(JS.getp(JS.getp(a, "effectHolder"), "abilityState"), "effectOrder"))))) if ((JS.truthy((null if JS.nullish(JS.getp(a, "effectHolder")) else JS.getp(JS.getp(a, "effectHolder"), "abilityState")))) and (JS.truthy((null if JS.nullish(JS.getp(b, "effectHolder")) else JS.getp(JS.getp(b, "effectHolder"), "abilityState"))))) else 0)))
	return (_t3 if JS.truthy(_t3) else 0)

static func compareLeftToRightOrder(a: Variant = null, b: Variant = null) -> Variant:
	var _t1: Variant = (-((JS.to_num(((JS.getp(b, "order") if JS.truthy(JS.getp(b, "order")) else 4294967296))) - JS.to_num(((JS.getp(a, "order") if JS.truthy(JS.getp(a, "order")) else 4294967296))))))
	var _t2: Variant = (_t1 if JS.truthy(_t1) else ((JS.to_num(((JS.getp(b, "priority") if JS.truthy(JS.getp(b, "priority")) else 0))) - JS.to_num(((JS.getp(a, "priority") if JS.truthy(JS.getp(a, "priority")) else 0))))))
	var _t3: Variant = (_t2 if JS.truthy(_t2) else (-((JS.to_num(((JS.getp(b, "index") if JS.truthy(JS.getp(b, "index")) else 0))) - JS.to_num(((JS.getp(a, "index") if JS.truthy(JS.getp(a, "index")) else 0)))))))
	return (_t3 if JS.truthy(_t3) else 0)

func speedSort(list: Variant = null, comparator: Variant = null) -> Variant:
	if _dyn.has("speedSort"):
		return JS.call_fn(_dyn["speedSort"], self, [list, comparator])
	if comparator == null:
		comparator = Callable(self, "comparePriority")
	if (list.size() < 2):
		return null
	var sorted: Variant = 0
	while ((sorted + 1) < list.size()):
		var nextIndexes: Variant = [sorted]
		var i: Variant = (sorted + 1)
		while (i < list.size()):
			var delta: Variant = JS.invoke(comparator, [JS.getp(list, JS.getp(nextIndexes, 0)), JS.getp(list, i)])
			if (delta < 0):
				i = i + 1
				continue
			if (delta > 0):
				nextIndexes = [i]
			if JS.seq(delta, 0):
				nextIndexes.append(i)
			i = i + 1
		var i_2: Variant = 0
		while (i_2 < nextIndexes.size()):
			var index: Variant = JS.getp(nextIndexes, i_2)
			if (not JS.seq(index, (sorted + i_2))):
				var _t1: Variant = [JS.getp(list, index), JS.getp(list, (sorted + i_2))]
				JS.setp(list, (sorted + i_2), JS.getp(_t1, 0))
				JS.setp(list, index, JS.getp(_t1, 1))
			i_2 = i_2 + 1
		if (nextIndexes.size() > 1):
			JS.call_method(self.prng, "shuffle", [list, sorted, (sorted + nextIndexes.size())])
		sorted = sorted + nextIndexes.size()
	return null

func eachEvent(eventid: Variant = null, effect: Variant = null, relayVar: Variant = null) -> Variant:
	if _dyn.has("eachEvent"):
		return JS.call_fn(_dyn["eachEvent"], self, [eventid, effect, relayVar])
	var actives: Variant = self.getAllActive()
	if ((not (JS.truthy(effect))) and (JS.truthy(self.effect))):
		effect = self.effect
	var _f1: Variant = func(a: Variant = null, b: Variant = null) -> Variant:
		return (b.speed - a.speed)
	self.speedSort(actives, _f1)
	var _it2: Variant = actives
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var pokemon: Variant = _it2[_i3]
		_i3 += 1
		self.runEvent(eventid, pokemon, JS.NULL, effect, relayVar)
	if (((eventid == "Weather")) and ((JS.to_num(self.gen) >= 7))):
		self.eachEvent("Update")
	return null

func fieldEvent(eventid: Variant = null, targets: Variant = null) -> Variant:
	if _dyn.has("fieldEvent"):
		return JS.call_fn(_dyn["fieldEvent"], self, [eventid, targets])
	var callbackName: Variant = ("on" + eventid)
	var getKey: Variant = null
	if (eventid == "Residual"):
		getKey = "duration"
	var handlers: Variant = self.findFieldEventHandlers(self.field, ("onField" + eventid), getKey)
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		if (((JS.to_num(side.n) < 2)) or (not (side.allySide))):
			handlers = JS.concat(handlers, [self.findSideEventHandlers(side, ("onSide" + eventid), getKey)])
		var _it3: Variant = side.active
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var active: Variant = _it3[_i4]
			_i4 += 1
			if not (active):
				continue
			if (eventid == "SwitchIn"):
				handlers = JS.concat(handlers, [self.findPokemonEventHandlers(active, ("onAny" + eventid))])
			if ((JS.truthy(targets)) and (not (JS.includes(targets, active)))):
				continue
			handlers = JS.concat(handlers, [self.findPokemonEventHandlers(active, callbackName, getKey)])
			handlers = JS.concat(handlers, [self.findSideEventHandlers(side, callbackName, null, active)])
			handlers = JS.concat(handlers, [self.findFieldEventHandlers(self.field, callbackName, null, active)])
			handlers = JS.concat(handlers, [self.findBattleEventHandlers(callbackName, getKey, active)])
	self.speedSort(handlers)
	while JS.truthy(handlers.size()):
		var handler: Variant = JS.getp(handlers, 0)
		handlers.pop_front()
		var effect: Variant = JS.getp(handler, "effect")
		if JS.getp((JS.getp(handler, "effectHolder")), "fainted"):
			if not (JS.truthy((null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "isSlotCondition")))):
				continue
		if (((((eventid == "Residual")) and (JS.truthy(JS.getp(handler, "end"))))) and (JS.truthy((null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "duration"))))):
			JS.setp(JS.getp(handler, "state"), "duration", JS.to_num(JS.getp(JS.getp(handler, "state"), "duration")) - 1)
			if not (JS.truthy(JS.getp(JS.getp(handler, "state"), "duration"))):
				var endCallArgs: Variant = (JS.getp(handler, "endCallArgs") if JS.truthy(JS.getp(handler, "endCallArgs")) else [JS.getp(handler, "effectHolder"), JS.getp(effect, "id")])
				JS.call_method(JS.getp(handler, "end"), "call", (JS.iter(endCallArgs)))
				if self.ended:
					return null
				continue
		if ((null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "target")) is PSPokemon):
			var expectedStateLocation: Variant = null
			if (((JS.getp(effect, "effectType") == "Ability")) and (not (JS.getp(JS.getp(handler, "state"), "id").begins_with("ability:")))):
				expectedStateLocation = JS.getp(JS.getp(handler, "state"), "target").abilityState
			elif (((JS.getp(effect, "effectType") == "Item")) and (not (JS.getp(JS.getp(handler, "state"), "id").begins_with("item:")))):
				expectedStateLocation = JS.getp(JS.getp(handler, "state"), "target").itemState
			elif (JS.getp(effect, "effectType") == "Status"):
				expectedStateLocation = JS.getp(JS.getp(handler, "state"), "target").statusState
			elif (JS.getp(effect, "effectType") == "Pokemon"):
				expectedStateLocation = JS.getp(JS.getp(handler, "state"), "target").speciesState
			else:
				expectedStateLocation = JS.getp(JS.getp(JS.getp(handler, "state"), "target").volatiles, JS.getp(effect, "id"))
			if (not JS.seq(expectedStateLocation, JS.getp(handler, "state"))):
				continue
		elif ((((null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "target")) is PSSide)) and (not (JS.truthy(JS.getp(JS.getp(handler, "state"), "isSlotCondition"))))):
			if (not JS.seq(JS.getp(JS.getp(JS.getp(handler, "state"), "target").sideConditions, JS.getp(effect, "id")), JS.getp(handler, "state"))):
				continue
		elif ((null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "target")) is PSField):
			var expectedStateLocation_2: Variant = null
			if (JS.getp(effect, "effectType") == "Weather"):
				expectedStateLocation_2 = JS.getp(JS.getp(handler, "state"), "target").weatherState
			elif (JS.getp(effect, "effectType") == "Terrain"):
				expectedStateLocation_2 = JS.getp(JS.getp(handler, "state"), "target").terrainState
			else:
				expectedStateLocation_2 = JS.getp(JS.getp(JS.getp(handler, "state"), "target").pseudoWeather, JS.getp(effect, "id"))
			if (not JS.seq(expectedStateLocation_2, JS.getp(handler, "state"))):
				continue
		var handlerEventid: Variant = eventid
		if JS.truthy(JS.getp((JS.getp(handler, "effectHolder")), "sideConditions")):
			handlerEventid = ("Side" + eventid)
		if JS.truthy(JS.getp((JS.getp(handler, "effectHolder")), "pseudoWeather")):
			handlerEventid = ("Field" + eventid)
		if JS.truthy(JS.getp(handler, "callback")):
			self.singleEvent(handlerEventid, effect, JS.getp(handler, "state"), JS.getp(handler, "effectHolder"), JS.NULL, JS.NULL, null, JS.getp(handler, "callback"))
		self.resolveFaints()
		if self.ended:
			return null
	return null

func singleEvent(eventid: Variant = null, effect: Variant = null, state: Variant = null, target: Variant = null, source: Variant = null, sourceEffect: Variant = null, relayVar: Variant = null, customCallback: Variant = null) -> Variant:
	if _dyn.has("singleEvent"):
		return JS.call_fn(_dyn["singleEvent"], self, [eventid, effect, state, target, source, sourceEffect, relayVar, customCallback])
	if (JS.to_num(self.eventDepth) >= 8):
		self.add("message", "STACK LIMIT EXCEEDED")
		self.add("message", "PLEASE REPORT IN BUG THREAD")
		self.add("message", ("Event: " + eventid))
		self.add("message", ("Parent event: " + JS.string(JS.getp(self.event, "id"))))
		JS.throw_error(JS.error("Stack overflow", "Error"))
		return null
	if ((self.log.size() - self.sentLogPos) > 1000):
		self.add("message", "LINE LIMIT EXCEEDED")
		self.add("message", "PLEASE REPORT IN BUG THREAD")
		self.add("message", ("Event: " + eventid))
		self.add("message", ("Parent event: " + JS.string(JS.getp(self.event, "id"))))
		JS.throw_error(JS.error("Infinite loop", "Error"))
		return null
	var hasRelayVar: Variant = true
	if (relayVar == null):
		relayVar = true
		hasRelayVar = false
	if (((((JS.getp(effect, "effectType") == "Status")) and ((target is PSPokemon)))) and ((not JS.seq(target.status, JS.getp(effect, "id"))))):
		return relayVar
	if (((((((eventid == "SwitchIn")) and ((JS.getp(effect, "effectType") == "Ability")))) and (JS.truthy(JS.getp(JS.getp(effect, "flags"), "breakable"))))) and (self.suppressingAbility(target))):
		self.debug((eventid + " handler suppressed by Mold Breaker"))
		return relayVar
	if (((((((((((not (eventid == "Start"))) and ((not (eventid == "TakeItem"))))) and ((not (eventid == "SetAbility"))))) and ((JS.getp(effect, "effectType") == "Item")))) and ((target is PSPokemon)))) and (target.ignoringItem())):
		self.debug((eventid + " handler suppressed by Embargo, Klutz or Magic Room"))
		return relayVar
	if (((((((not (eventid == "End"))) and ((JS.getp(effect, "effectType") == "Ability")))) and ((target is PSPokemon)))) and (target.ignoringAbility())):
		self.debug((eventid + " handler suppressed by Gastro Acid or Neutralizing Gas"))
		return relayVar
	if (((((((((JS.getp(effect, "effectType") == "Weather")) and ((not (eventid == "FieldStart"))))) and ((not (eventid == "FieldResidual"))))) and ((not (eventid == "FieldEnd"))))) and (self.field.suppressingWeather())):
		self.debug((eventid + " handler suppressed by Air Lock"))
		return relayVar
	var callback: Variant = (customCallback if JS.truthy(customCallback) else JS.getp((effect), ("on" + eventid)))
	if (callback == null):
		return relayVar
	var parentEffect: Variant = self.effect
	var parentEffectState: Variant = self.effectState
	var parentEvent: Variant = self.event
	self.effect = effect
	self.effectState = (state if JS.truthy(state) else self.initEffectState({}))
	self.event = {"id": eventid, "target": target, "source": source, "effect": sourceEffect}
	self.eventDepth = JS.to_num(self.eventDepth) + 1
	var args: Variant = [target, source, sourceEffect]
	if hasRelayVar:
		JS.unshift(args, [relayVar])
	var returnVal: Variant = null
	if (JS.type_of(callback) == "function"):
		returnVal = JS.call_fn(callback, self, JS.iter(args))
	else:
		returnVal = callback
	self.eventDepth = JS.to_num(self.eventDepth) - 1
	self.effect = parentEffect
	self.effectState = parentEffectState
	self.event = parentEvent
	return (relayVar if (returnVal == null) else returnVal)

func runEvent(eventid: Variant = null, target: Variant = null, source: Variant = null, sourceEffect: Variant = null, relayVar: Variant = null, onEffect: Variant = null, fastExit: Variant = null) -> Variant:
	if _dyn.has("runEvent"):
		return JS.call_fn(_dyn["runEvent"], self, [eventid, target, source, sourceEffect, relayVar, onEffect, fastExit])
	if (JS.to_num(self.eventDepth) >= 8):
		self.add("message", "STACK LIMIT EXCEEDED")
		self.add("message", "PLEASE REPORT IN BUG THREAD")
		self.add("message", ("Event: " + eventid))
		self.add("message", ("Parent event: " + JS.string(JS.getp(self.event, "id"))))
		JS.throw_error(JS.error("Stack overflow", "Error"))
		return null
	if not (JS.truthy(target)):
		target = self
	var effectSource: Variant = JS.NULL
	if (source is PSPokemon):
		effectSource = source
	var handlers: Variant = self.findEventHandlers(target, eventid, effectSource)
	if onEffect:
		if not (JS.truthy(sourceEffect)):
			JS.throw_error(JS.error("onEffect passed without an effect", "Error"))
			return null
		var callback: Variant = JS.getp((sourceEffect), ("on" + eventid))
		if (not (callback == null)):
			if (target is Array):
				JS.throw_error(JS.error("", "Error"))
				return null
			JS.unshift(handlers, [self.resolvePriority({"effect": sourceEffect, "callback": callback, "state": self.initEffectState({}), "end": JS.NULL, "effectHolder": target}, ("on" + eventid))])
	if JS.includes(["Invulnerability", "TryHit", "DamagingHit", "EntryHazard"], eventid):
		JS.sort(handlers, PSBattle.compareLeftToRightOrder)
	elif fastExit:
		JS.sort(handlers, PSBattle.compareRedirectOrder)
	else:
		self.speedSort(handlers)
	var hasRelayVar: Variant = 1
	var args: Variant = [target, source, sourceEffect]
	if (((relayVar == null)) or (JS.is_null(relayVar))):
		relayVar = true
		hasRelayVar = 0
	else:
		JS.unshift(args, [relayVar])
	var parentEvent: Variant = self.event
	self.event = {"id": eventid, "target": target, "source": source, "effect": sourceEffect, "modifier": 1}
	self.eventDepth = JS.to_num(self.eventDepth) + 1
	var targetRelayVars: Variant = []
	if (target is Array):
		if (relayVar is Array):
			targetRelayVars = relayVar
		else:
			var i: Variant = 0
			while (i < target.size()):
				JS.setp(targetRelayVars, i, true)
				i = i + 1
	var _it1: Variant = handlers
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var handler: Variant = _it1[_i2]
		_i2 += 1
		if (not (JS.getp(handler, "index") == null)):
			if ((not (JS.truthy(JS.getp(targetRelayVars, JS.getp(handler, "index"))))) and (not (((JS.seq(JS.getp(targetRelayVars, JS.getp(handler, "index")), 0)) and ((eventid == "DamagingHit")))))):
				continue
			if JS.getp(handler, "target"):
				JS.setp(args, hasRelayVar, JS.getp(handler, "target"))
				JS.setp(self.event, "target", JS.getp(handler, "target"))
			if JS.truthy(hasRelayVar):
				JS.setp(args, 0, JS.getp(targetRelayVars, JS.getp(handler, "index")))
		var effect: Variant = JS.getp(handler, "effect")
		var effectHolder: Variant = JS.getp(handler, "effectHolder")
		if (((JS.getp(effect, "effectType") == "Status")) and ((not JS.seq(JS.getp((effectHolder), "status"), JS.getp(effect, "id"))))):
			continue
		if (((((JS.getp(effect, "effectType") == "Ability")) and (JS.truthy(JS.getp(JS.getp(effect, "flags"), "breakable"))))) and (self.suppressingAbility(effectHolder))):
			if JS.truthy(JS.getp(JS.getp(effect, "flags"), "breakable")):
				self.debug((eventid + " handler suppressed by Mold Breaker"))
				continue
			if not (JS.truthy(JS.getp(effect, "num"))):
				var AttackingEvents: Variant = {"BeforeMove": 1, "BasePower": 1, "Immunity": 1, "RedirectTarget": 1, "Heal": 1, "SetStatus": 1, "CriticalHit": 1, "ModifyAtk": 1, "ModifyDef": 1, "ModifySpA": 1, "ModifySpD": 1, "ModifySpe": 1, "ModifyAccuracy": 1, "ModifyBoost": 1, "ModifyDamage": 1, "ModifySecondaries": 1, "ModifyWeight": 1, "TryAddVolatile": 1, "TryHit": 1, "TryHitSide": 1, "TryMove": 1, "Boost": 1, "DragOut": 1, "Effectiveness": 1}
				if JS.has_key(AttackingEvents, eventid):
					self.debug((eventid + " handler suppressed by Mold Breaker"))
					continue
				elif (((eventid == "Damage")) and (JS.seq((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")), "Move"))):
					self.debug((eventid + " handler suppressed by Mold Breaker"))
					continue
		if (((((((((((not (eventid == "Start"))) and ((not (eventid == "SwitchIn"))))) and ((not (eventid == "TakeItem"))))) and ((JS.getp(effect, "effectType") == "Item")))) and ((effectHolder is PSPokemon)))) and (effectHolder.ignoringItem())):
			if (not (eventid == "Update")):
				self.debug((eventid + " handler suppressed by Embargo, Klutz or Magic Room"))
			continue
		elif (((((((not (eventid == "End"))) and ((JS.getp(effect, "effectType") == "Ability")))) and ((effectHolder is PSPokemon)))) and (effectHolder.ignoringAbility())):
			if (not (eventid == "Update")):
				self.debug((eventid + " handler suppressed by Gastro Acid or Neutralizing Gas"))
			continue
		if (((((((((JS.getp(effect, "effectType") == "Weather")) or ((eventid == "Weather")))) and ((not (eventid == "Residual"))))) and ((not (eventid == "End"))))) and (self.field.suppressingWeather())):
			self.debug((eventid + " handler suppressed by Air Lock"))
			continue
		var returnVal: Variant = null
		if (JS.type_of(JS.getp(handler, "callback")) == "function"):
			var parentEffect: Variant = self.effect
			var parentEffectState: Variant = self.effectState
			self.effect = JS.getp(handler, "effect")
			self.effectState = (JS.getp(handler, "state") if JS.truthy(JS.getp(handler, "state")) else self.initEffectState({}))
			JS.setp(self.effectState, "target", effectHolder)
			returnVal = JS.call_method(JS.getp(handler, "callback"), "apply", [self, args])
			self.effect = parentEffect
			self.effectState = parentEffectState
		else:
			returnVal = JS.getp(handler, "callback")
		if (not (returnVal == null)):
			relayVar = returnVal
			if ((not (JS.truthy(relayVar))) or (fastExit)):
				if (not (JS.getp(handler, "index") == null)):
					JS.setp(targetRelayVars, JS.getp(handler, "index"), relayVar)
					var _f3: Variant = func(val: Variant = null) -> Variant:
						return (not JS.truthy(val))
					if JS.every(targetRelayVars, _f3):
						break
				else:
					break
			if JS.truthy(hasRelayVar):
				JS.setp(args, 0, relayVar)
	self.eventDepth = JS.to_num(self.eventDepth) - 1
	if (((JS.type_of(relayVar) == "number")) and (JS.seq(relayVar, JS.num(abs(JS.floor_(relayVar)))))):
		relayVar = self.modify(relayVar, JS.getp(self.event, "modifier"))
	self.event = parentEvent
	return (targetRelayVars if (target is Array) else relayVar)

func priorityEvent(eventid: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null, relayVar: Variant = null, onEffect: Variant = null) -> Variant:
	if _dyn.has("priorityEvent"):
		return JS.call_fn(_dyn["priorityEvent"], self, [eventid, target, source, effect, relayVar, onEffect])
	return self.runEvent(eventid, target, source, effect, relayVar, onEffect, true)

func resolvePriority(h: Variant = null, callbackName: Variant = null) -> Variant:
	if _dyn.has("resolvePriority"):
		return JS.call_fn(_dyn["resolvePriority"], self, [h, callbackName])
	var handler: Variant = h
	var _t1: Variant = JS.getp((JS.getp(handler, "effect")), (callbackName + "Order"))
	JS.setp(handler, "order", (_t1 if JS.truthy(_t1) else false))
	var _t2: Variant = JS.getp((JS.getp(handler, "effect")), (callbackName + "Priority"))
	JS.setp(handler, "priority", (_t2 if JS.truthy(_t2) else 0))
	var _t3: Variant = JS.getp((JS.getp(handler, "effect")), (callbackName + "SubOrder"))
	JS.setp(handler, "subOrder", (_t3 if JS.truthy(_t3) else 0))
	if not (JS.truthy(JS.getp(handler, "subOrder"))):
		var effectTypeOrder: Variant = {"Condition": 2, "Weather": 5, "Format": 5, "Rule": 5, "Ruleset": 5, "Ability": 7, "Item": 8}
		JS.setp(handler, "subOrder", (JS.getp(effectTypeOrder, JS.getp(JS.getp(handler, "effect"), "effectType")) if JS.truthy(JS.getp(effectTypeOrder, JS.getp(JS.getp(handler, "effect"), "effectType"))) else 0))
		if (JS.getp(JS.getp(handler, "effect"), "effectType") == "Condition"):
			if ((null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "target")) is PSSide):
				if JS.truthy(JS.getp(JS.getp(handler, "state"), "isSlotCondition")):
					JS.setp(handler, "subOrder", 3)
				else:
					JS.setp(handler, "subOrder", 4)
			elif ((null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "target")) is PSField):
				JS.setp(handler, "subOrder", 5)
		elif (JS.getp(JS.getp(handler, "effect"), "effectType") == "Ability"):
			if (((JS.getp(JS.getp(handler, "effect"), "name") == "Poison Touch")) or ((JS.getp(JS.getp(handler, "effect"), "name") == "Perish Body"))):
				JS.setp(handler, "subOrder", 6)
			elif (JS.getp(JS.getp(handler, "effect"), "name") == "Stall"):
				JS.setp(handler, "subOrder", 9)
	if ((callbackName.ends_with("SwitchIn")) or (callbackName.ends_with("RedirectTarget"))):
		JS.setp(handler, "effectOrder", (null if JS.nullish(JS.getp(handler, "state")) else JS.getp(JS.getp(handler, "state"), "effectOrder")))
	if ((JS.getp(handler, "effectHolder")) and (JS.truthy(JS.getp((JS.getp(handler, "effectHolder")), "getStat")))):
		var pokemon: Variant = JS.getp(handler, "effectHolder")
		JS.setp(handler, "speed", pokemon.speed)
		if (((((JS.getp(JS.getp(handler, "effect"), "effectType") == "Ability")) and ((JS.getp(JS.getp(handler, "effect"), "name") == "Magic Bounce")))) and ((callbackName == "onAllyTryHitSide"))):
			JS.setp(handler, "speed", pokemon.getStat("spe", true, true))
		if callbackName.ends_with("SwitchIn"):
			JS.setp(handler, "speed", JS.getp(handler, "speed") - JS.div(JS.index_of(self.speedOrder, pokemon.getFieldPositionValue()), ((self.activePerHalf * 2))))
	return handler

func getCallback(target: Variant = null, effect: Variant = null, callbackName: Variant = null) -> Variant:
	if _dyn.has("getCallback"):
		return JS.call_fn(_dyn["getCallback"], self, [target, effect, callbackName])
	var callback: Variant = JS.getp((effect), callbackName)
	if (((target is PSPokemon)) and ((callbackName == "onSwitchIn"))):
		if (((((callback == null)) and (not (JS.truthy(JS.getp((effect), "onAnySwitchIn")))))) and (((JS.includes(["Ability", "Item"], JS.getp(effect, "effectType"))) or ((((JS.getp(effect, "effectType") == "Status")) and (JS.includes(["ability", "item"], JS.getp(JS.call_method(JS.getp(effect, "id"), "split", [":"]), 0)))))))):
			callback = JS.getp((effect), "onStart")
		if ((((JS.seq(self.gen, 3)) and (JS.truthy(JS.getp((effect), "onAfterEntryHazard"))))) and ((((JS.getp(effect, "effectType") == "Ability")) or ((((JS.getp(effect, "effectType") == "Status")) and ((JS.getp(JS.call_method(JS.getp(effect, "id"), "split", [":"]), 0) == "ability"))))))):
			callback = (JS.getp((effect), "onAfterEntryHazard") if JS.seq(self.turn, 0) else null)
	return callback

func findEventHandlers(target: Variant = null, eventName: Variant = null, source: Variant = null) -> Variant:
	if _dyn.has("findEventHandlers"):
		return JS.call_fn(_dyn["findEventHandlers"], self, [target, eventName, source])
	var handlers: Variant = []
	if (target is Array):
		var _it1: Variant = JS.iter(JS.entries_of(target))
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var _t3: Variant = _it1[_i2]
			var i: Variant = JS.getp(_t3, 0)
			var pokemon: Variant = JS.getp(_t3, 1)
			_i2 += 1
			var curHandlers: Variant = self.findEventHandlers(pokemon, eventName, source)
			var _it4: Variant = curHandlers
			var _i5: Variant = 0
			while _i5 < _it4.size():
				var handler: Variant = _it4[_i5]
				_i5 += 1
				JS.setp(handler, "target", pokemon)
				JS.setp(handler, "index", i)
			handlers = JS.concat(handlers, [curHandlers])
		return handlers
	var shouldBubbleDown: Variant = (target is PSSide)
	var prefixedHandlers: Variant = (not JS.includes(["BeforeTurn", "Update", "Weather", "WeatherChange", "TerrainChange"], eventName))
	if (((target is PSPokemon)) and (((target.isActive) or ((null if JS.nullish(source) else source.isActive))))):
		handlers = self.findPokemonEventHandlers(target, ("on" + eventName))
		if prefixedHandlers:
			var _it6: Variant = target.alliesAndSelf()
			var _i7: Variant = 0
			while _i7 < _it6.size():
				var allyActive: Variant = _it6[_i7]
				_i7 += 1
				JS.push(handlers, JS.iter(self.findPokemonEventHandlers(allyActive, ("onAlly" + eventName))))
				JS.push(handlers, JS.iter(self.findPokemonEventHandlers(allyActive, ("onAny" + eventName))))
			var _it8: Variant = target.foes()
			var _i9: Variant = 0
			while _i9 < _it8.size():
				var foeActive: Variant = _it8[_i9]
				_i9 += 1
				JS.push(handlers, JS.iter(self.findPokemonEventHandlers(foeActive, ("onFoe" + eventName))))
				JS.push(handlers, JS.iter(self.findPokemonEventHandlers(foeActive, ("onAny" + eventName))))
		target = target.side
	if ((source) and (prefixedHandlers)):
		JS.push(handlers, JS.iter(self.findPokemonEventHandlers(source, ("onSource" + eventName))))
	if (target is PSSide):
		var _it10: Variant = self.sides
		var _i11: Variant = 0
		while _i11 < _it10.size():
			var side: Variant = _it10[_i11]
			_i11 += 1
			if shouldBubbleDown:
				var _it12: Variant = side.active
				var _i13: Variant = 0
				while _i13 < _it12.size():
					var active: Variant = _it12[_i13]
					_i13 += 1
					if ((JS.seq(side, target)) or (JS.seq(side, target.allySide))):
						handlers = JS.concat(handlers, [self.findPokemonEventHandlers(active, ("on" + eventName))])
					elif prefixedHandlers:
						handlers = JS.concat(handlers, [self.findPokemonEventHandlers(active, ("onFoe" + eventName))])
					if prefixedHandlers:
						handlers = JS.concat(handlers, [self.findPokemonEventHandlers(active, ("onAny" + eventName))])
			if (((JS.to_num(side.n) < 2)) or (not (side.allySide))):
				if ((JS.seq(side, target)) or (JS.seq(side, target.allySide))):
					JS.push(handlers, JS.iter(self.findSideEventHandlers(side, ("on" + eventName))))
				elif prefixedHandlers:
					JS.push(handlers, JS.iter(self.findSideEventHandlers(side, ("onFoe" + eventName))))
				if prefixedHandlers:
					JS.push(handlers, JS.iter(self.findSideEventHandlers(side, ("onAny" + eventName))))
	JS.push(handlers, JS.iter(self.findFieldEventHandlers(self.field, ("on" + eventName))))
	JS.push(handlers, JS.iter(self.findBattleEventHandlers(("on" + eventName))))
	return handlers

func findPokemonEventHandlers(pokemon: Variant = null, callbackName: Variant = null, getKey: Variant = null) -> Variant:
	if _dyn.has("findPokemonEventHandlers"):
		return JS.call_fn(_dyn["findPokemonEventHandlers"], self, [pokemon, callbackName, getKey])
	var handlers: Variant = []
	var status: Variant = pokemon.getStatus()
	var callback: Variant = self.getCallback(pokemon, status, callbackName)
	if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(pokemon.statusState, getKey)))))):
		handlers.append(self.resolvePriority({"effect": status, "callback": callback, "state": pokemon.statusState, "end": Callable(pokemon, "clearStatus"), "effectHolder": pokemon}, callbackName))
	for _k1: Variant in JS.keys(pokemon.volatiles):
		var id: Variant = _k1
		var volatileState: Variant = JS.getp(pokemon.volatiles, id)
		var volatile: Variant = self.dex.conditions.getByID(id)
		callback = self.getCallback(pokemon, volatile, callbackName)
		if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(volatileState, getKey)))))):
			handlers.append(self.resolvePriority({"effect": volatile, "callback": callback, "state": volatileState, "end": Callable(pokemon, "removeVolatile"), "effectHolder": pokemon}, callbackName))
	var ability: Variant = pokemon.getAbility()
	callback = self.getCallback(pokemon, ability, callbackName)
	if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(pokemon.abilityState, getKey)))))):
		handlers.append(self.resolvePriority({"effect": ability, "callback": callback, "state": pokemon.abilityState, "end": Callable(pokemon, "clearAbility"), "effectHolder": pokemon}, callbackName))
	var item: Variant = pokemon.getItem()
	callback = self.getCallback(pokemon, item, callbackName)
	if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(pokemon.itemState, getKey)))))):
		handlers.append(self.resolvePriority({"effect": item, "callback": callback, "state": pokemon.itemState, "end": Callable(pokemon, "clearItem"), "effectHolder": pokemon}, callbackName))
	var species: Variant = pokemon.baseSpecies
	callback = self.getCallback(pokemon, species, callbackName)
	if (not (callback == null)):
		var _f2: Variant = func() -> void:
			pass
		handlers.append(self.resolvePriority({"effect": species, "callback": callback, "state": pokemon.speciesState, "end": _f2, "effectHolder": pokemon}, callbackName))
	var side: Variant = pokemon.side
	for _k3: Variant in JS.keys(JS.getp(side.slotConditions, pokemon.position)):
		var conditionid: Variant = _k3
		var slotConditionState: Variant = JS.getp(JS.getp(side.slotConditions, pokemon.position), conditionid)
		var slotCondition: Variant = self.dex.conditions.getByID(conditionid)
		callback = self.getCallback(pokemon, slotCondition, callbackName)
		if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(slotConditionState, getKey)))))):
			handlers.append(self.resolvePriority({"effect": slotCondition, "callback": callback, "state": slotConditionState, "end": Callable(side, "removeSlotCondition"), "endCallArgs": [side, pokemon, JS.getp(slotCondition, "id")], "effectHolder": pokemon}, callbackName))
	return handlers

func findBattleEventHandlers(callbackName: Variant = null, getKey: Variant = null, customHolder: Variant = null) -> Variant:
	if _dyn.has("findBattleEventHandlers"):
		return JS.call_fn(_dyn["findBattleEventHandlers"], self, [callbackName, getKey, customHolder])
	var handlers: Variant = []
	var callback: Variant = null
	var format: Variant = self.format
	callback = self.getCallback(self, format, callbackName)
	if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(self.formatData, getKey)))))):
		handlers.append(self.resolvePriority({"effect": format, "callback": callback, "state": self.formatData, "end": JS.NULL, "effectHolder": (customHolder if (customHolder) else self)}, callbackName))
	var _t1: Variant = (JS.truthy(self.events))
	if _t1:
		callback = JS.getp(self.events, callbackName)
		_t1 = (not ((callback) == null))
	if _t1:
		var _it2: Variant = JS.iter(callback)
		var _i3: Variant = 0
		while _i3 < _it2.size():
			var handler: Variant = _it2[_i3]
			_i3 += 1
			var state: Variant = (self.formatData if JS.seq(JS.getp(JS.getp(handler, "target"), "effectType"), "Format") else JS.NULL)
			handlers.append({"effect": JS.getp(handler, "target"), "callback": JS.getp(handler, "callback"), "state": state, "end": JS.NULL, "effectHolder": (customHolder if (customHolder) else self), "priority": JS.getp(handler, "priority"), "order": JS.getp(handler, "order"), "subOrder": JS.getp(handler, "subOrder")})
	return handlers

func findFieldEventHandlers(field: Variant = null, callbackName: Variant = null, getKey: Variant = null, customHolder: Variant = null) -> Variant:
	if _dyn.has("findFieldEventHandlers"):
		return JS.call_fn(_dyn["findFieldEventHandlers"], self, [field, callbackName, getKey, customHolder])
	var handlers: Variant = []
	var callback: Variant = null
	for _k1: Variant in JS.keys(field.pseudoWeather):
		var id: Variant = _k1
		var pseudoWeatherState: Variant = JS.getp(field.pseudoWeather, id)
		var pseudoWeather: Variant = self.dex.conditions.getByID(id)
		callback = self.getCallback(field, pseudoWeather, callbackName)
		if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(pseudoWeatherState, getKey)))))):
			handlers.append(self.resolvePriority({"effect": pseudoWeather, "callback": callback, "state": pseudoWeatherState, "end": (JS.NULL if customHolder else Callable(field, "removePseudoWeather")), "effectHolder": (customHolder if (customHolder) else field)}, callbackName))
	var weather: Variant = field.getWeather()
	callback = self.getCallback(field, weather, callbackName)
	if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(self.field.weatherState, getKey)))))):
		handlers.append(self.resolvePriority({"effect": weather, "callback": callback, "state": self.field.weatherState, "end": (JS.NULL if customHolder else Callable(field, "clearWeather")), "effectHolder": (customHolder if (customHolder) else field)}, callbackName))
	var terrain: Variant = field.getTerrain()
	callback = self.getCallback(field, terrain, callbackName)
	if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(field.terrainState, getKey)))))):
		handlers.append(self.resolvePriority({"effect": terrain, "callback": callback, "state": field.terrainState, "end": (JS.NULL if customHolder else Callable(field, "clearTerrain")), "effectHolder": (customHolder if (customHolder) else field)}, callbackName))
	return handlers

func findSideEventHandlers(side: Variant = null, callbackName: Variant = null, getKey: Variant = null, customHolder: Variant = null) -> Variant:
	if _dyn.has("findSideEventHandlers"):
		return JS.call_fn(_dyn["findSideEventHandlers"], self, [side, callbackName, getKey, customHolder])
	var handlers: Variant = []
	for _k1: Variant in JS.keys(side.sideConditions):
		var id: Variant = _k1
		var sideConditionData: Variant = JS.getp(side.sideConditions, id)
		var sideCondition: Variant = self.dex.conditions.getByID(id)
		var callback: Variant = self.getCallback(side, sideCondition, callbackName)
		if (((not (callback == null))) or (((getKey) and (JS.truthy(JS.getp(sideConditionData, getKey)))))):
			handlers.append(self.resolvePriority({"effect": sideCondition, "callback": callback, "state": sideConditionData, "end": (JS.NULL if customHolder else Callable(side, "removeSideCondition")), "effectHolder": (customHolder if (customHolder) else side)}, callbackName))
	return handlers

func onEvent(eventid: Variant = null, target: Variant = null, ...rest: Array) -> Variant:
	if _dyn.has("onEvent"):
		return JS.call_fn(_dyn["onEvent"], self, [eventid, target] + rest)
	if not (eventid):
		JS.throw_error(JS.error("Event handlers must have an event to listen to", "TypeError"))
		return null
	if not (target):
		JS.throw_error(JS.error("Event handlers must have a target", "TypeError"))
		return null
	if not (JS.truthy(rest.size())):
		JS.throw_error(JS.error("Event handlers must have a callback", "TypeError"))
		return null
	if (not (JS.getp(target, "effectType") == "Format")):
		JS.throw_error(JS.error((JS.getp(target, "name") + " is a " + JS.getp(target, "effectType") + " but only Format targets are supported right now"), "TypeError"))
		return null
	var callback: Variant = null
	var priority: Variant = null
	var order: Variant = null
	var subOrder: Variant = null
	var data: Variant = null
	if JS.seq(rest.size(), 1):
		var _t1: Variant = rest
		callback = JS.getp(_t1, 0)
		priority = 0
		order = false
		subOrder = 0
	else:
		var _t2: Variant = rest
		data = JS.getp(_t2, 0)
		callback = JS.getp(_t2, 1)
		if (JS.type_of(data) == "object"):
			priority = (JS.getp(data, "priority") if JS.truthy(JS.getp(data, "priority")) else 0)
			order = (JS.getp(data, "order") if JS.truthy(JS.getp(data, "order")) else false)
			subOrder = (JS.getp(data, "subOrder") if JS.truthy(JS.getp(data, "subOrder")) else 0)
		else:
			priority = (data if JS.truthy(data) else 0)
			order = false
			subOrder = 0
	var eventHandler: Variant = {"callback": callback, "target": target, "priority": priority, "order": order, "subOrder": subOrder}
	if not (JS.truthy(self.events)):
		self.events = {}
	var callbackName: Variant = ("on" + eventid)
	var eventHandlers: Variant = JS.getp(self.events, callbackName)
	if (eventHandlers == null):
		JS.setp(self.events, callbackName, [eventHandler])
	else:
		JS.call_method(eventHandlers, "push", [eventHandler])
	return null

func checkMoveMakesContact(move: Variant = null, attacker: Variant = null, defender: Variant = null, announcePads: Variant = null) -> Variant:
	if _dyn.has("checkMoveMakesContact"):
		return JS.call_fn(_dyn["checkMoveMakesContact"], self, [move, attacker, defender, announcePads])
	if announcePads == null:
		announcePads = false
	if ((JS.truthy(JS.getp(JS.getp(move, "flags"), "contact"))) and (attacker.hasItem("protectivepads"))):
		if announcePads:
			self.add("-activate", defender, JS.getp(self.effect, "fullname"))
			self.add("-activate", attacker, "item: Protective Pads")
		return false
	return (not not (JS.truthy(JS.getp(JS.getp(move, "flags"), "contact"))))

func checkMoveBypassesProtect(move: Variant = null, attacker: Variant = null, defender: Variant = null, blockStatus: Variant = null) -> Variant:
	if _dyn.has("checkMoveBypassesProtect"):
		return JS.call_fn(_dyn["checkMoveBypassesProtect"], self, [move, attacker, defender, blockStatus])
	if blockStatus == null:
		blockStatus = true
	if (((((((not (JS.getp(move, "category") == "Status"))) or (blockStatus))) and (JS.truthy(JS.getp(JS.getp(move, "flags"), "protect"))))) and (JS.truthy(self.runEvent("HitProtect", attacker, defender, move)))):
		return false
	if ((JS.getp(move, "isZOrMaxPowered")) and (not (JS.includes(["gmaxoneblow", "gmaxrapidflow"], JS.getp(move, "id"))))):
		JS.setp(defender.getMoveHitData(move), "bypassProtect", true)
	return true

func skillSwap(source: Variant = null, target: Variant = null) -> Variant:
	if _dyn.has("skillSwap"):
		return JS.call_fn(_dyn["skillSwap"], self, [source, target])
	if ((source.fainted) or (target.fainted)):
		return false
	if ((JS.truthy(JS.getp(source.volatiles, "dynamax"))) or (JS.truthy(JS.getp(target.volatiles, "dynamax")))):
		return false
	var sourceAbility: Variant = source.getAbility()
	var targetAbility: Variant = target.getAbility()
	if ((JS.truthy(JS.getp(JS.getp(sourceAbility, "flags"), "failskillswap"))) or (JS.truthy(JS.getp(JS.getp(targetAbility, "flags"), "failskillswap")))):
		return false
	if (((JS.to_num(self.gen) <= 5)) and (JS.seq(JS.getp(sourceAbility, "id"), JS.getp(targetAbility, "id")))):
		return false
	var sourceEffect: Variant = self.dex.conditions.get_("skillswap")
	var targetCanBeSet: Variant = self.runEvent("SetAbility", target, source, sourceEffect, sourceAbility)
	if not (JS.truthy(targetCanBeSet)):
		return targetCanBeSet
	var sourceCanBeSet: Variant = self.runEvent("SetAbility", source, source, sourceEffect, targetAbility)
	if not (JS.truthy(sourceCanBeSet)):
		return sourceCanBeSet
	if (((JS.to_num(self.gen) <= 4)) or (source.isAlly(target))):
		self.add("-activate", source, "Skill Swap", "", "", ("[of] " + JS.string(target)))
		if (JS.to_num(self.gen) > 4):
			self.hint("Skill Swap does not announce the abilities of the Pokémon when used between allies.")
	else:
		self.add("-activate", source, "Skill Swap", JS.getp(targetAbility, "name"), JS.getp(sourceAbility, "name"), ("[of] " + JS.string(target)))
	self.singleEvent("End", sourceAbility, source.abilityState, source)
	self.singleEvent("End", targetAbility, target.abilityState, target)
	source.ability = JS.getp(targetAbility, "id")
	target.ability = JS.getp(sourceAbility, "id")
	source.abilityState = self.initEffectState({"id": JS.invoke(PSDexMod.toID, [source.ability]), "target": source})
	target.abilityState = self.initEffectState({"id": JS.invoke(PSDexMod.toID, [target.ability]), "target": target})
	source.volatileStaleness = null
	if not (source.isAlly(target)):
		target.volatileStaleness = "external"
	if (JS.to_num(self.gen) > 3):
		self.singleEvent("Start", sourceAbility, target.abilityState, target)
		self.singleEvent("Start", targetAbility, source.abilityState, source)
	return null

func getPokemon(fullname: Variant = null) -> Variant:
	if _dyn.has("getPokemon"):
		return JS.call_fn(_dyn["getPokemon"], self, [fullname])
	if (not (JS.type_of(fullname) == "string")):
		fullname = fullname.fullname
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = side.pokemon
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var pokemon: Variant = _it3[_i4]
			_i4 += 1
			if JS.seq(pokemon.fullname, fullname):
				return pokemon
	return JS.NULL

func getAllPokemon() -> Variant:
	if _dyn.has("getAllPokemon"):
		return JS.call_fn(_dyn["getAllPokemon"], self, [])
	var pokemonList: Variant = []
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		JS.push(pokemonList, JS.iter(side.pokemon))
	return pokemonList

func getAllActive(includeFainted: Variant = null) -> Variant:
	if _dyn.has("getAllActive"):
		return JS.call_fn(_dyn["getAllActive"], self, [includeFainted])
	var pokemonList: Variant = []
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = side.active
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var pokemon: Variant = _it3[_i4]
			_i4 += 1
			if ((pokemon) and (((includeFainted) or (not (pokemon.fainted))))):
				pokemonList.append(pokemon)
	return pokemonList

func makeRequest(type: Variant = null) -> Variant:
	if _dyn.has("makeRequest"):
		return JS.call_fn(_dyn["makeRequest"], self, [type])
	if type:
		self.requestState = type
		var _it1: Variant = self.sides
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var side: Variant = _it1[_i2]
			_i2 += 1
			side.clearChoice()
	else:
		type = self.requestState
	var _it3: Variant = self.sides
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var side_2: Variant = _it3[_i4]
		_i4 += 1
		side_2.activeRequest = JS.NULL
	if (type == "teampreview"):
		var pickedTeamSize: Variant = self.ruleTable.pickedTeamSize
		self.add(("teampreview" + (("|" + JS.string(pickedTeamSize)) if JS.truthy(pickedTeamSize) else "")))
	var requests: Variant = self.getRequests(type)
	var i: Variant = 0
	while (i < self.sides.size()):
		JS.getp(self.sides, i).activeRequest = JS.getp(requests, i)
		i = i + 1
	self.sentRequests = false
	var _f5: Variant = func(side_3: Variant = null) -> Variant:
		return side_3.isChoiceDone()
	if JS.every(self.sides, _f5):
		JS.throw_error(JS.error("Choices are done immediately after a request", "Error"))
		return null
	return null

func clearRequest() -> Variant:
	if _dyn.has("clearRequest"):
		return JS.call_fn(_dyn["clearRequest"], self, [])
	self.requestState = ""
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		side.activeRequest = JS.NULL
		side.clearChoice()
	return null

func getRequests(type: Variant = null) -> Variant:
	if _dyn.has("getRequests"):
		return JS.call_fn(_dyn["getRequests"], self, [type])
	var requests: Variant = JS.fill(JS.new_array([self.sides.size()]), JS.NULL)
	var _sw1: Variant = type
	if JS.seq(_sw1, "switch"):
		var i: Variant = 0
		while (i < self.sides.size()):
			var side: Variant = JS.getp(self.sides, i)
			if not (JS.truthy(side.pokemonLeft)):
				i = i + 1
				continue
			var _f2: Variant = func(pokemon: Variant = null) -> Variant:
				return (not not (JS.truthy((null if JS.nullish(pokemon) else pokemon.switchFlag))))
			var switchTable: Variant = JS.map(side.active, _f2)
			if JS.some(switchTable, JS.truthy):
				JS.setp(requests, i, {"forceSwitch": switchTable, "side": side.getRequestData()})
			i = i + 1
	elif JS.seq(_sw1, "teampreview"):
		var i_2: Variant = 0
		while (i_2 < self.sides.size()):
			var side_2: Variant = JS.getp(self.sides, i_2)
			var maxChosenTeamSize: Variant = (self.ruleTable.pickedTeamSize if JS.truthy(self.ruleTable.pickedTeamSize) else null)
			JS.setp(requests, i_2, {"teamPreview": true, "maxChosenTeamSize": maxChosenTeamSize, "side": side_2.getRequestData()})
			i_2 = i_2 + 1
	else:
		var i_3: Variant = 0
		while (i_3 < self.sides.size()):
			var side_3: Variant = JS.getp(self.sides, i_3)
			if not (JS.truthy(side_3.pokemonLeft)):
				i_3 = i_3 + 1
				continue
			var _f3: Variant = func(pokemon_2: Variant = null) -> Variant:
				return (null if JS.nullish(pokemon_2) else pokemon_2.getMoveRequestData())
			var activeData: Variant = JS.map(side_3.active, _f3)
			JS.setp(requests, i_3, {"active": activeData, "side": side_3.getRequestData()})
			if side_3.allySide:
				JS.setp((JS.getp(requests, i_3)), "ally", side_3.allySide.getRequestData(true))
			i_3 = i_3 + 1
	var multipleRequestsExist: Variant = (JS.filter(requests, JS.truthy).size() >= 2)
	var i_4: Variant = 0
	while (i_4 < self.sides.size()):
		if JS.truthy(JS.getp(requests, i_4)):
			if ((not (self.supportCancel)) or (not (multipleRequestsExist))):
				JS.setp(JS.getp(requests, i_4), "noCancel", true)
		else:
			JS.setp(requests, i_4, {"wait": true, "side": JS.getp(self.sides, i_4).getRequestData()})
		i_4 = i_4 + 1
	return requests

func tiebreak() -> Variant:
	if _dyn.has("tiebreak"):
		return JS.call_fn(_dyn["tiebreak"], self, [])
	if self.ended:
		return false
	self.inputLog.append(">tiebreak")
	self.add("message", "Time's up! Going to tiebreaker...")
	var _f2: Variant = func(side: Variant = null) -> Variant:
		var _f1: Variant = func(pokemon: Variant = null) -> Variant:
			return (not pokemon.fainted)
		return (JS.filter(side.pokemon, _f1).size())
	var notFainted: Variant = JS.map(self.sides, _f2)
	var _f3: Variant = func(side_2: Variant = null, i: Variant = null) -> Variant:
		return ((side_2.name + ": " + JS.string(JS.getp(notFainted, i)) + " Pokemon left"))
	self.add("-message", JS.join(JS.map(self.sides, _f3), "; "))
	var maxNotFainted: Variant = JS.max_.callv(JS.iter(notFainted))
	var _f4: Variant = func(side_3: Variant = null, i_2: Variant = null) -> Variant:
		return JS.seq(JS.getp(notFainted, i_2), maxNotFainted)
	var tiedSides: Variant = JS.filter(self.sides, _f4)
	if (tiedSides.size() <= 1):
		return self.win(JS.getp(tiedSides, 0))
	var _f7: Variant = func(side_4: Variant = null) -> Variant:
		var _f5: Variant = func(pokemon_2: Variant = null) -> Variant:
			return JS.div(pokemon_2.hp, pokemon_2.maxhp)
		var _f6: Variant = func(a: Variant = null, b: Variant = null) -> Variant:
			return (a + b)
		return (JS.div((JS.reduce(JS.map(side_4.pokemon, _f5), _f6) * 100), 6))
	var hpPercentage: Variant = JS.map(tiedSides, _f7)
	var _f8: Variant = func(side_5: Variant = null, i_3: Variant = null) -> Variant:
		return ((side_5.name + ": " + JS.string(JS.round_(JS.getp(hpPercentage, i_3))) + "% total HP left"))
	self.add("-message", JS.join(JS.map(tiedSides, _f8), "; "))
	var maxPercentage: Variant = JS.max_.callv(JS.iter(hpPercentage))
	var _f9: Variant = func(side_6: Variant = null, i_4: Variant = null) -> Variant:
		return JS.seq(JS.getp(hpPercentage, i_4), maxPercentage)
	tiedSides = JS.filter(tiedSides, _f9)
	if (tiedSides.size() <= 1):
		return self.win(JS.getp(tiedSides, 0))
	var _f12: Variant = func(side_7: Variant = null) -> Variant:
		var _f10: Variant = func(pokemon_3: Variant = null) -> Variant:
			return pokemon_3.hp
		var _f11: Variant = func(a_2: Variant = null, b_2: Variant = null) -> Variant:
			return (a_2 + b_2)
		return (JS.reduce(JS.map(side_7.pokemon, _f10), _f11))
	var hpTotal: Variant = JS.map(tiedSides, _f12)
	var _f13: Variant = func(side_8: Variant = null, i_5: Variant = null) -> Variant:
		return ((side_8.name + ": " + JS.string(JS.round_(JS.getp(hpTotal, i_5))) + " total HP left"))
	self.add("-message", JS.join(JS.map(tiedSides, _f13), "; "))
	var maxTotal: Variant = JS.max_.callv(JS.iter(hpTotal))
	var _f14: Variant = func(side_9: Variant = null, i_6: Variant = null) -> Variant:
		return JS.seq(JS.getp(hpTotal, i_6), maxTotal)
	tiedSides = JS.filter(tiedSides, _f14)
	if (tiedSides.size() <= 1):
		return self.win(JS.getp(tiedSides, 0))
	return self.tie()

func forceWin(side: Variant = null) -> Variant:
	if _dyn.has("forceWin"):
		return JS.call_fn(_dyn["forceWin"], self, [side])
	if side == null:
		side = JS.NULL
	if self.ended:
		return false
	self.inputLog.append(((">forcewin " + side) if side else ">forcetie"))
	return self.win(side)

func tie() -> Variant:
	if _dyn.has("tie"):
		return JS.call_fn(_dyn["tie"], self, [])
	return self.win()

func win(side: Variant = null) -> Variant:
	if _dyn.has("win"):
		return JS.call_fn(_dyn["win"], self, [side])
	if self.ended:
		return false
	if ((side) and ((JS.type_of(side) == "string"))):
		side = self.getSide(side)
	elif ((not (side)) or (not (JS.includes(self.sides, side)))):
		side = JS.NULL
	self.winner = (side.name if side else "")
	self.add("")
	if (null if JS.nullish(side) else side.allySide):
		self.add("win", ((side.name + " & ") + side.allySide.name))
	elif side:
		self.add("win", side.name)
	else:
		self.add("tie")
	self.ended = true
	self.requestState = ""
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var s: Variant = _it1[_i2]
		_i2 += 1
		if s:
			s.activeRequest = JS.NULL
	return true

func lose(side: Variant = null) -> Variant:
	if _dyn.has("lose"):
		return JS.call_fn(_dyn["lose"], self, [side])
	if (JS.type_of(side) == "string"):
		side = self.getSide(side)
	if not (side):
		return null
	if (not (self.gameType == "freeforall")):
		return self.win(side.foe)
	if not (JS.truthy(side.pokemonLeft)):
		return null
	side.pokemonLeft = 0
	if not JS.nullish(JS.getp(side.active, 0)):
		JS.getp(side.active, 0).faint()
	self.resolveFaints({"checkWinIfNoFaints": true})
	if ((not (self.ended)) and (side.requestState)):
		side.emitRequest({"wait": true, "side": side.getRequestData()})
		side.clearChoice()
		if self.allChoicesDone():
			self.commitChoices()
	return true

func canSwitch(side: Variant = null) -> Variant:
	if _dyn.has("canSwitch"):
		return JS.call_fn(_dyn["canSwitch"], self, [side])
	return self.possibleSwitches(side).size()

func getRandomSwitchable(side: Variant = null) -> Variant:
	if _dyn.has("getRandomSwitchable"):
		return JS.call_fn(_dyn["getRandomSwitchable"], self, [side])
	var canSwitchIn: Variant = self.possibleSwitches(side)
	return (self.sample(canSwitchIn) if JS.truthy(canSwitchIn.size()) else JS.NULL)

func possibleSwitches(side: Variant = null) -> Variant:
	if _dyn.has("possibleSwitches"):
		return JS.call_fn(_dyn["possibleSwitches"], self, [side])
	if not (JS.truthy(side.pokemonLeft)):
		return []
	var _f1: Variant = func(action: Variant = null) -> Variant:
		return JS.getp(action, "target")
	var queuedSwitchIns: Variant = JS.map(self.queue.getSwitches(side), _f1)
	var canSwitchIn: Variant = []
	var i: Variant = side.active.size()
	while (i < side.pokemon.size()):
		var pokemon: Variant = JS.getp(side.pokemon, i)
		if ((not (pokemon.fainted)) and (not (JS.includes(queuedSwitchIns, pokemon)))):
			canSwitchIn.append(pokemon)
		i = i + 1
	return canSwitchIn

func swapPosition(pokemon: Variant = null, newPosition: Variant = null, attributes: Variant = null) -> Variant:
	if _dyn.has("swapPosition"):
		return JS.call_fn(_dyn["swapPosition"], self, [pokemon, newPosition, attributes])
	if (newPosition >= pokemon.side.active.size()):
		JS.throw_error(JS.error("Invalid swap position", "Error"))
		return null
	var target: Variant = JS.getp(pokemon.side.active, newPosition)
	if (((not JS.seq(newPosition, 1))) and (((not (target)) or (target.fainted)))):
		return false
	self.add("swap", pokemon, newPosition, (attributes if (attributes) else ""))
	var side: Variant = pokemon.side
	JS.setp(side.pokemon, pokemon.position, target)
	JS.setp(side.pokemon, newPosition, pokemon)
	JS.setp(side.active, pokemon.position, JS.getp(side.pokemon, pokemon.position))
	JS.setp(side.active, newPosition, JS.getp(side.pokemon, newPosition))
	if target:
		target.position = pokemon.position
	pokemon.position = newPosition
	self.runEvent("Swap", target, pokemon)
	self.runEvent("Swap", pokemon, target)
	return true

func getAtSlot(slot: Variant = null) -> Variant:
	if _dyn.has("getAtSlot"):
		return JS.call_fn(_dyn["getAtSlot"], self, [slot])
	if not (JS.truthy(slot)):
		return JS.NULL
	var side: Variant = JS.getp(self.sides, (JS.call_method(slot, "charCodeAt", [1]) - 49))
	var position: Variant = (JS.call_method(slot, "charCodeAt", [2]) - 97)
	var positionOffset: Variant = (JS.floor_(JS.div(side.n, 2)) * side.active.size())
	return JS.getp(side.active, (position - positionOffset))

func faint(pokemon: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if _dyn.has("faint"):
		return JS.call_fn(_dyn["faint"], self, [pokemon, source, effect])
	pokemon.faint(source, effect)
	return null

func endTurn() -> Variant:
	if _dyn.has("endTurn"):
		return JS.call_fn(_dyn["endTurn"], self, [])
	self.turn = JS.to_num(self.turn) + 1
	self.lastSuccessfulMoveThisTurn = JS.NULL
	var dynamaxEnding: Variant = []
	var _it1: Variant = self.getAllActive()
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var pokemon: Variant = _it1[_i2]
		_i2 += 1
		if (JS.to_num((null if JS.nullish(JS.getp(pokemon.volatiles, "dynamax")) else JS.getp(JS.getp(pokemon.volatiles, "dynamax"), "turns"))) <= 0):
			dynamaxEnding.append(pokemon)
	if (dynamaxEnding.size() > 1):
		self.updateSpeed()
		self.speedSort(dynamaxEnding)
	var _it3: Variant = dynamaxEnding
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var pokemon_2: Variant = _it3[_i4]
		_i4 += 1
		pokemon_2.removeVolatile("dynamax")
	if JS.seq(self.gen, 1):
		var _it5: Variant = self.getAllActive()
		var _i6: Variant = 0
		while _i6 < _it5.size():
			var pokemon_3: Variant = _it5[_i6]
			_i6 += 1
			if JS.truthy(JS.getp(pokemon_3.volatiles, "partialtrappinglock")):
				var target: Variant = JS.getp(JS.getp(pokemon_3.volatiles, "partialtrappinglock"), "locked")
				if (((JS.to_num(JS.getp(target, "hp")) <= 0)) or (not (JS.truthy(JS.getp(JS.getp(target, "volatiles"), "partiallytrapped"))))):
					JS.del(pokemon_3.volatiles, "partialtrappinglock")
			if JS.truthy(JS.getp(pokemon_3.volatiles, "partiallytrapped")):
				var source: Variant = JS.getp(JS.getp(pokemon_3.volatiles, "partiallytrapped"), "source")
				if (((JS.to_num(JS.getp(source, "hp")) <= 0)) or (not (JS.truthy(JS.getp(JS.getp(source, "volatiles"), "partialtrappinglock"))))):
					JS.del(pokemon_3.volatiles, "partiallytrapped")
			if JS.truthy(JS.getp(pokemon_3.volatiles, "fakepartiallytrapped")):
				var counterpart: Variant = JS.getp(JS.getp(pokemon_3.volatiles, "fakepartiallytrapped"), "counterpart")
				if (((JS.to_num(JS.getp(counterpart, "hp")) <= 0)) or (not (JS.truthy(JS.getp(JS.getp(counterpart, "volatiles"), "fakepartiallytrapped"))))):
					JS.del(pokemon_3.volatiles, "fakepartiallytrapped")
	var trappedBySide: Variant = []
	var stalenessBySide: Variant = []
	var _it7: Variant = self.sides
	var _i8: Variant = 0
	while _i8 < _it7.size():
		var side: Variant = _it7[_i8]
		_i8 += 1
		var sideTrapped: Variant = true
		var sideStaleness: Variant = null
		var _it9: Variant = side.active
		var _i10: Variant = 0
		while _i10 < _it9.size():
			var pokemon_4: Variant = _it9[_i10]
			_i10 += 1
			if not (pokemon_4):
				continue
			pokemon_4.moveThisTurn = ""
			pokemon_4.newlySwitched = false
			pokemon_4.moveLastTurnResult = pokemon_4.moveThisTurnResult
			pokemon_4.moveThisTurnResult = null
			if (not JS.seq(self.turn, 1)):
				pokemon_4.usedItemThisTurn = false
				pokemon_4.statsRaisedThisTurn = false
				pokemon_4.statsLoweredThisTurn = false
				pokemon_4.hurtThisTurn = JS.NULL
			pokemon_4.maybeDisabled = false
			pokemon_4.maybeLocked = false
			var _it11: Variant = pokemon_4.moveSlots
			var _i12: Variant = 0
			while _i12 < _it11.size():
				var moveSlot: Variant = _it11[_i12]
				_i12 += 1
				JS.setp(moveSlot, "disabled", false)
				JS.setp(moveSlot, "disabledSource", "")
			self.runEvent("DisableMove", pokemon_4)
			var _it13: Variant = pokemon_4.moveSlots
			var _i14: Variant = 0
			while _i14 < _it13.size():
				var moveSlot_2: Variant = _it13[_i14]
				_i14 += 1
				var activeMove: Variant = self.dex.getActiveMove(JS.getp(moveSlot_2, "id"))
				self.singleEvent("DisableMove", activeMove, JS.NULL, pokemon_4)
				if ((JS.truthy(JS.getp(JS.getp(activeMove, "flags"), "cantusetwice"))) and (JS.seq((null if JS.nullish(pokemon_4.lastMove) else JS.getp(pokemon_4.lastMove, "id")), JS.getp(moveSlot_2, "id")))):
					pokemon_4.disableMove(JS.getp(pokemon_4.lastMove, "id"))
			if ((JS.truthy(pokemon_4.getLastAttackedBy())) and ((JS.to_num(self.gen) >= 7))):
				pokemon_4.knownType = true
			var i: Variant = (pokemon_4.attackedBy.size() - 1)
			while (i >= 0):
				var attack: Variant = JS.getp(pokemon_4.attackedBy, i)
				if JS.getp(attack, "source").isActive:
					JS.setp(attack, "thisTurn", false)
				else:
					JS.splice(pokemon_4.attackedBy, JS.index_of(pokemon_4.attackedBy, attack), 1, [])
				i = i - 1
			if (((JS.to_num(self.gen) >= 7)) and (not (pokemon_4.terastallized))):
				var seenPokemon: Variant = (pokemon_4.illusion if (pokemon_4.illusion) else pokemon_4)
				var realTypeString: Variant = JS.join(seenPokemon.getTypes(true), "/")
				if (not JS.seq(realTypeString, seenPokemon.apparentType)):
					self.add("-start", pokemon_4, "typechange", realTypeString, "[silent]")
					seenPokemon.apparentType = realTypeString
					if pokemon_4.addedType:
						self.add("-start", pokemon_4, "typeadd", pokemon_4.addedType, "[silent]")
			pokemon_4.maybeTrapped = false
			pokemon_4.trapped = pokemon_4.maybeTrapped
			self.runEvent("TrapPokemon", pokemon_4)
			if ((not (pokemon_4.knownType)) or (self.dex.getImmunity("trapped", pokemon_4))):
				self.runEvent("MaybeTrapPokemon", pokemon_4)
			if (JS.to_num(self.gen) > 2):
				var _it15: Variant = pokemon_4.foes()
				var _i16: Variant = 0
				while _i16 < _it15.size():
					var source_2: Variant = _it15[_i16]
					_i16 += 1
					var species: Variant = ((source_2.illusion if (source_2.illusion) else source_2)).species
					if not (JS.truthy(JS.getp(species, "abilities"))):
						continue
					for _k17: Variant in JS.keys(JS.getp(species, "abilities")):
						var abilitySlot: Variant = _k17
						var abilityName: Variant = JS.getp(JS.getp(species, "abilities"), abilitySlot)
						if JS.seq(abilityName, source_2.ability):
							continue
						var ruleTable: Variant = self.ruleTable
						if ((((JS.call_method(ruleTable, "has", ["+hackmons"])) or (not (JS.call_method(ruleTable, "has", ["obtainableabilities"]))))) and (not (JS.getp(self.format, "team")))):
							continue
						elif (((abilitySlot == "H")) and (JS.getp(species, "unreleasedHidden"))):
							continue
						var ability: Variant = self.dex.abilities.get_(abilityName)
						if JS.call_method(ruleTable, "has", [("-ability:" + JS.string(JS.getp(ability, "id")))]):
							continue
						if ((pokemon_4.knownType) and (not (self.dex.getImmunity("trapped", pokemon_4)))):
							continue
						self.singleEvent("FoeMaybeTrapPokemon", ability, {}, pokemon_4, source_2)
			if pokemon_4.fainted:
				continue
			sideTrapped = ((sideTrapped) and (pokemon_4.trapped))
			var staleness: Variant = (pokemon_4.volatileStaleness if (pokemon_4.volatileStaleness) else pokemon_4.staleness)
			if staleness:
				sideStaleness = (sideStaleness if JS.seq(sideStaleness, "external") else staleness)
			pokemon_4.activeTurns = JS.to_num(pokemon_4.activeTurns) + 1
		trappedBySide.append(sideTrapped)
		stalenessBySide.append(sideStaleness)
		side.faintedLastTurn = side.faintedThisTurn
		side.faintedThisTurn = JS.NULL
	if self.maybeTriggerEndlessBattleClause(trappedBySide, stalenessBySide):
		return null
	var _f18: Variant = func(side_2: Variant = null) -> Variant:
		return JS.seq(side_2.pokemonLeft, 1)
	if (((self.gameType == "triples")) and (JS.every(self.sides, _f18))):
		var actives: Variant = self.getAllActive()
		if (((actives.size() > 1)) and (not (JS.getp(actives, 0).isAdjacent(JS.getp(actives, 1))))):
			self.swapPosition(JS.getp(actives, 0), 1, "[silent]")
			self.swapPosition(JS.getp(actives, 1), 1, "[silent]")
			self.add("-center")
	self.add("turn", self.turn)
	if (self.gameType == "multi"):
		var _it19: Variant = self.sides
		var _i20: Variant = 0
		while _i20 < _it19.size():
			var side_3: Variant = _it19[_i20]
			_i20 += 1
			if side_3.canDynamaxNow():
				if JS.seq(self.turn, 1):
					self.addSplit(side_3.id, ["-candynamax", side_3.id])
				else:
					self.add("-candynamax", side_3.id)
	if JS.seq(self.gen, 2):
		self.quickClawRoll = self.randomChance(60, 256)
	if JS.seq(self.gen, 3):
		self.quickClawRoll = self.randomChance(1, 5)
	self.makeRequest("move")
	return null

func maybeTriggerEndlessBattleClause(trappedBySide: Variant = null, stalenessBySide: Variant = null) -> Variant:
	if _dyn.has("maybeTriggerEndlessBattleClause"):
		return JS.call_fn(_dyn["maybeTriggerEndlessBattleClause"], self, [trappedBySide, stalenessBySide])
	if (JS.to_num(self.gen) <= 1):
		var _f7: Variant = func(side: Variant = null) -> Variant:
			var _f1: Variant = func(pokemon: Variant = null) -> Variant:
				return ((pokemon.fainted) or (pokemon.hasType("Ghost")))
			var foeAllGhosts: Variant = JS.every(side.foe.pokemon, _f1)
			var _f3: Variant = func(pokemon_2: Variant = null) -> Variant:
				var _f2: Variant = func(moveid: Variant = null) -> Variant:
					return (moveid == "transform")
				return (((pokemon_2.fainted) or ((((((not (self.dex.currentMod == "gen1stadium"))) or ((not JS.seq(JS.getp(pokemon_2.species, "id"), "ditto"))))) and (JS.every(pokemon_2.moves, _f2))))))
			var foeAllTransform: Variant = JS.every(side.foe.pokemon, _f3)
			var _f6: Variant = func(pokemon_3: Variant = null) -> Variant:
				var _f4: Variant = func(moveid_2: Variant = null) -> Variant:
					return (moveid_2 == "transform")
				var _f5: Variant = func(slot: Variant = null) -> Variant:
					return JS.seq(JS.getp(slot, "pp"), 0)
				return (((((((pokemon_3.fainted) or (JS.seq(pokemon_3.status, "frz")))) or (((JS.every(pokemon_3.moves, _f4)) and (foeAllTransform))))) or (((JS.every(pokemon_3.moveSlots, _f5)) and (foeAllGhosts)))))
			return JS.every(side.pokemon, _f6)
		var noProgressPossible: Variant = JS.every(self.sides, _f7)
		if noProgressPossible:
			self.add("-message", "This battle cannot progress. Endless Battle Clause activated!")
			return self.tie()
	if (JS.to_num(self.turn) <= 100):
		return null
	if (JS.to_num(self.turn) > 1000):
		self.add("message", "It is turn 1000. You have hit the turn limit!")
		self.tie()
		return true
	if (((((((JS.to_num(self.turn) >= 500)) and (JS.seq(JS.mod(self.turn, 100), 0)))) or ((((JS.to_num(self.turn) >= 900)) and (JS.seq(JS.mod(self.turn, 10), 0)))))) or ((JS.to_num(self.turn) >= 990))):
		var turnsLeft: Variant = (1000 - self.turn)
		var turnsLeftText: Variant = (("1 turn" if JS.seq(turnsLeft, 1) else (JS.string(turnsLeft) + " turns")))
		self.add("bigerror", ("You will auto-tie if the battle doesn't end in " + turnsLeftText + " (on turn 1000)."))
	if not (JS.call_method(self.ruleTable, "has", ["endlessbattleclause"])):
		return null
	if (self.gameType == "freeforall"):
		return null
	var _f8: Variant = func(s: Variant = null) -> Variant:
		return (not not (s))
	var _f9: Variant = func(s_2: Variant = null) -> Variant:
		return (s_2 == "external")
	if ((not (JS.every(stalenessBySide, _f8))) or (not (JS.some(stalenessBySide, _f9)))):
		return null
	var canSwitch: Variant = []
	var _it10: Variant = JS.iter(JS.entries_of(trappedBySide))
	var _i11: Variant = 0
	while _i11 < _it10.size():
		var _t12: Variant = _it10[_i11]
		var i: Variant = JS.getp(_t12, 0)
		var trapped: Variant = JS.getp(_t12, 1)
		_i11 += 1
		JS.setp(canSwitch, i, false)
		if trapped:
			break
		var side_2: Variant = JS.getp(self.sides, i)
		var _it13: Variant = side_2.pokemon
		var _i14: Variant = 0
		while _i14 < _it13.size():
			var pokemon_4: Variant = _it13[_i14]
			_i14 += 1
			if ((not (pokemon_4.fainted)) and (not (((pokemon_4.volatileStaleness) or (pokemon_4.staleness))))):
				JS.setp(canSwitch, i, true)
				break
	var _f15: Variant = func(s_3: Variant = null) -> Variant:
		return s_3
	if JS.every(canSwitch, _f15):
		return null
	var losers: Variant = []
	var _it16: Variant = self.sides
	var _i17: Variant = 0
	while _i17 < _it16.size():
		var side_3: Variant = _it16[_i17]
		_i17 += 1
		var berry: Variant = false
		var cycle: Variant = false
		var _it18: Variant = side_3.pokemon
		var _i19: Variant = 0
		while _i19 < _it18.size():
			var pokemon_5: Variant = _it18[_i19]
			_i19 += 1
			berry = PSPokemonMod.RESTORATIVE_BERRIES.has(JS.invoke(PSDexMod.toID, [JS.getp(pokemon_5.set_, "item")]))
			if ((JS.includes(["harvest", "pickup"], JS.invoke(PSDexMod.toID, [JS.getp(pokemon_5.set_, "ability")]))) or (JS.includes(JS.map(JS.getp(pokemon_5.set_, "moves"), PSDexMod.toID), "recycle"))):
				cycle = true
			if ((berry) and (cycle)):
				break
		if ((berry) and (cycle)):
			losers.append(side_3)
	if JS.seq(losers.size(), 1):
		var loser: Variant = JS.getp(losers, 0)
		self.add("-message", (loser.name + "'s team started with the rudimentary means to perform restorative berry-cycling and thus loses."))
		return self.win(loser.foe)
	if JS.seq(losers.size(), self.sides.size()):
		self.add("-message", "Each side's team started with the rudimentary means to perform restorative berry-cycling.")
	return self.tie()

func start() -> Variant:
	if _dyn.has("start"):
		return JS.call_fn(_dyn["start"], self, [])
	if self.deserialized:
		return null
	var _f1: Variant = func(side: Variant = null) -> Variant:
		return (not not (side))
	if not (JS.every(self.sides, _f1)):
		JS.throw_error(JS.error(("Missing sides: " + JS.join(self.sides, ",")), "Error"))
		return null
	if self.started:
		JS.throw_error(JS.error("Battle already started", "Error"))
		return null
	var format: Variant = self.format
	self.started = true
	if (self.gameType == "multi"):
		JS.getp(self.sides, 1).foe = JS.getp(self.sides, 2)
		JS.getp(self.sides, 0).foe = JS.getp(self.sides, 3)
		JS.getp(self.sides, 2).foe = JS.getp(self.sides, 1)
		JS.getp(self.sides, 3).foe = JS.getp(self.sides, 0)
		JS.getp(self.sides, 1).allySide = JS.getp(self.sides, 3)
		JS.getp(self.sides, 0).allySide = JS.getp(self.sides, 2)
		JS.getp(self.sides, 2).allySide = JS.getp(self.sides, 0)
		JS.getp(self.sides, 3).allySide = JS.getp(self.sides, 1)
		JS.getp(self.sides, 2).sideConditions = JS.getp(self.sides, 0).sideConditions
		JS.getp(self.sides, 3).sideConditions = JS.getp(self.sides, 1).sideConditions
	else:
		JS.getp(self.sides, 1).foe = JS.getp(self.sides, 0)
		JS.getp(self.sides, 0).foe = JS.getp(self.sides, 1)
		if (self.sides.size() > 2):
			JS.getp(self.sides, 2).foe = JS.getp(self.sides, 3)
			JS.getp(self.sides, 3).foe = JS.getp(self.sides, 2)
	self.add("gen", self.gen)
	self.add("tier", JS.getp(format, "name"))
	if self.rated:
		if JS.seq(self.rated, "Rated battle"):
			self.rated = true
		self.add("rated", (self.rated if (JS.type_of(self.rated) == "string") else ""))
	(null if JS.nullish(JS.getp(format, "onBegin")) else JS.call_fn(JS.getp(format, "onBegin"), self, []))
	var _it2: Variant = JS.iter(JS.call_method(self.ruleTable, "keys", []))
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var rule: Variant = _it2[_i3]
		_i3 += 1
		if "+*-!".contains(JS.char_at(rule, 0)):
			continue
		var subFormat: Variant = self.dex.formats.get_(rule)
		(null if JS.nullish(JS.getp(subFormat, "onBegin")) else JS.call_fn(JS.getp(subFormat, "onBegin"), self, []))
	var _f4: Variant = func(side_2: Variant = null) -> Variant:
		return (not JS.getp(side_2.pokemon, 0))
	if JS.some(self.sides, _f4):
		JS.throw_error(JS.error("Battle not started: A player has an empty team.", "Error"))
		return null
	if self.debugMode:
		self.checkEVBalance()
	if JS.truthy(JS.getp(format, "customRules")):
		var plural: Variant = ("" if JS.seq(JS.getp(format, "customRules").size(), 1) else "s")
		var open: Variant = (" open" if (JS.getp(format, "customRules").size() <= 5) else "")
		self.add(("raw|<div class=\"infobox\"><details class=\"readmore\"" + open + "><summary><strong>" + JS.string(JS.getp(format, "customRules").size()) + " custom rule" + plural + ":</strong></summary> " + JS.join(JS.getp(format, "customRules"), ", ") + "</details></div>"))
	self.runPickTeam()
	self.queue.addChoice({"choice": "start"})
	self.midTurn = true
	if not (self.requestState):
		self.turnLoop()
	return null

func restart(send: Variant = null) -> Variant:
	if _dyn.has("restart"):
		return JS.call_fn(_dyn["restart"], self, [send])
	if not (self.deserialized):
		JS.throw_error(JS.error("Attempt to restart a battle which has not been deserialized", "Error"))
		return null
	JS.setp((self), "send", send)
	return null

func runPickTeam() -> Variant:
	if _dyn.has("runPickTeam"):
		return JS.call_fn(_dyn["runPickTeam"], self, [])
	(null if JS.nullish(JS.getp(self.format, "onTeamPreview")) else JS.call_fn(JS.getp(self.format, "onTeamPreview"), self, []))
	var _it1: Variant = JS.iter(JS.call_method(self.ruleTable, "keys", []))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var rule: Variant = _it1[_i2]
		_i2 += 1
		if "+*-!".contains(JS.char_at(rule, 0)):
			continue
		var subFormat: Variant = self.dex.formats.get_(rule)
		(null if JS.nullish(JS.getp(subFormat, "onTeamPreview")) else JS.call_fn(JS.getp(subFormat, "onTeamPreview"), self, []))
	if (self.requestState == "teampreview"):
		return null
	if JS.truthy(self.ruleTable.pickedTeamSize):
		self.add("clearpoke")
		var _it3: Variant = self.getAllPokemon()
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var pokemon: Variant = _it3[_i4]
			_i4 += 1
			var details: Variant = JS.replace(JS.replace(JS.replace(pokemon.details, ", shiny", ""), JS.regex("(Zacian|Zamazenta)(?!-Crowned)", "g"), "$1-*"), JS.regex("(Xerneas)(-[a-zA-Z?-]+)?", "g"), "$1-*")
			self.addSplit(pokemon.side.id, ["poke", pokemon.side.id, details, ""])
		self.makeRequest("teampreview")
	return null

func checkEVBalance() -> Variant:
	if _dyn.has("checkEVBalance"):
		return JS.call_fn(_dyn["checkEVBalance"], self, [])
	var limitedEVs: Variant = JS.NULL
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var _f4: Variant = func(pokemon: Variant = null) -> Variant:
			var _f3: Variant = func(a: Variant = null, b: Variant = null) -> Variant:
				return (a + b)
			return (JS.reduce(JS.values(JS.getp(pokemon.set_, "evs")), _f3, 0) > 510)
		var sideLimitedEVs: Variant = (not JS.some(side.pokemon, _f4))
		if JS.is_null(limitedEVs):
			limitedEVs = sideLimitedEVs
		elif (not JS.seq(limitedEVs, sideLimitedEVs)):
			self.add("bigerror", "Warning: One player isn't adhering to a 510 EV limit, and the other player is.")
	return null

func boost(boost: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null, isSecondary: Variant = null, isSelf: Variant = null) -> Variant:
	if _dyn.has("boost"):
		return JS.call_fn(_dyn["boost"], self, [boost, target, source, effect, isSecondary, isSelf])
	if target == null:
		target = JS.NULL
	if source == null:
		source = JS.NULL
	if effect == null:
		effect = JS.NULL
	if isSecondary == null:
		isSecondary = false
	if isSelf == null:
		isSelf = false
	if JS.truthy(self.event):
		if not (target):
			target = JS.getp(self.event, "target")
		if not (source):
			source = JS.getp(self.event, "source")
		if not JS.truthy(effect):
			effect = self.effect
	if not (JS.truthy((null if JS.nullish(target) else target.hp))):
		return 0
	if not (target.isActive):
		return false
	if (((JS.to_num(self.gen) > 5)) and (not (JS.truthy(target.side.foePokemonLeft())))):
		return false
	boost = self.runEvent("ChangeBoost", target, source, effect, JS.merge([boost]))
	boost = target.getCappedBoost(boost)
	boost = self.runEvent("TryBoost", target, source, effect, JS.merge([boost]))
	var success: Variant = JS.NULL
	var boosted: Variant = isSecondary
	var boostName: Variant = null
	for _k1: Variant in JS.keys(boost):
		boostName = _k1
		var currentBoost: Variant = {JS.key(boostName): JS.getp(boost, boostName)}
		var boostBy: Variant = target.boostBy(currentBoost)
		var msg: Variant = "-boost"
		if (((JS.to_num(JS.getp(boost, boostName)) < 0)) or (JS.seq(JS.getp(target.boosts, boostName), -6))):
			msg = "-unboost"
			boostBy = (-boostBy)
		if JS.truthy(boostBy):
			success = true
			var _sw2: Variant = (null if JS.nullish(effect) else JS.getp(effect, "id"))
			var _ft3: Variant = false
			var _cont4: Variant = false
			while true:
				if _ft3 or JS.seq(_sw2, "bellydrum") or JS.seq(_sw2, "angerpoint"):
					_ft3 = true
					self.add("-setboost", target, "atk", JS.getp(target.boosts, "atk"), ("[from] " + JS.getp(effect, "fullname")))
					break
				if _ft3 or JS.seq(_sw2, "bellydrum2"):
					_ft3 = true
					self.add(msg, target, boostName, boostBy, "[silent]")
					self.hint("In Gen 2, Belly Drum boosts by 2 when it fails.")
					break
				if _ft3 or JS.seq(_sw2, "zpower"):
					_ft3 = true
					self.add(msg, target, boostName, boostBy, "[zeffect]")
					break
				if _ft3 or true:
					_ft3 = true
					if not (JS.truthy(effect)):
						break
					if (JS.getp(effect, "effectType") == "Move"):
						self.add(msg, target, boostName, boostBy)
					elif (JS.getp(effect, "effectType") == "Item"):
						self.add(msg, target, boostName, boostBy, ("[from] item: " + JS.getp(effect, "name")))
					else:
						if (((JS.getp(effect, "effectType") == "Ability")) and (not (boosted))):
							self.add("-ability", target, JS.getp(effect, "name"), "boost")
							boosted = true
						self.add(msg, target, boostName, boostBy)
					break
				break
			if _cont4:
				continue
			self.runEvent("AfterEachBoost", target, source, effect, currentBoost)
		elif JS.seq((null if JS.nullish(effect) else JS.getp(effect, "effectType")), "Ability"):
			if ((isSecondary) or (isSelf)):
				self.add(msg, target, boostName, boostBy)
		elif ((not (isSecondary)) and (not (isSelf))):
			self.add(msg, target, boostName, boostBy)
	self.runEvent("AfterBoost", target, source, effect, boost)
	if success:
		var _f5: Variant = func(x: Variant = null) -> Variant:
			return (x > 0)
		if JS.some(JS.values(boost), _f5):
			target.statsRaisedThisTurn = true
		var _f6: Variant = func(x_2: Variant = null) -> Variant:
			return (x_2 < 0)
		if JS.some(JS.values(boost), _f6):
			target.statsLoweredThisTurn = true
	return success

func spreadDamage(damage: Variant = null, targetArray: Variant = null, source: Variant = null, effect: Variant = null, instafaint: Variant = null) -> Variant:
	if _dyn.has("spreadDamage"):
		return JS.call_fn(_dyn["spreadDamage"], self, [damage, targetArray, source, effect, instafaint])
	if targetArray == null:
		targetArray = JS.NULL
	if source == null:
		source = JS.NULL
	if effect == null:
		effect = JS.NULL
	if instafaint == null:
		instafaint = false
	if not (JS.truthy(targetArray)):
		return [0]
	var retVals: Variant = []
	if (((JS.type_of(effect) == "string")) or (not (JS.truthy(effect)))):
		effect = self.dex.conditions.getByID(((effect if (effect) else "")))
	var _it1: Variant = JS.iter(JS.entries_of(damage))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var i: Variant = JS.getp(_t3, 0)
		var curDamage: Variant = JS.getp(_t3, 1)
		_i2 += 1
		var target: Variant = JS.getp(targetArray, i)
		var targetDamage: Variant = curDamage
		if not (((JS.truthy(targetDamage)) or (JS.seq(targetDamage, 0)))):
			JS.setp(retVals, i, targetDamage)
			continue
		if ((not (target)) or (not (JS.truthy(target.hp)))):
			JS.setp(retVals, i, 0)
			continue
		if not (target.isActive):
			JS.setp(retVals, i, false)
			continue
		if (not JS.seq(targetDamage, 0)):
			targetDamage = JS.call_fn(self.clampIntRange, self, [targetDamage, 1])
		if (not JS.seq(JS.getp(effect, "id"), "strugglerecoil")):
			if (((JS.getp(effect, "effectType") == "Weather")) and (not (target.runStatusImmunity(JS.getp(effect, "id"))))):
				self.debug("weather immunity")
				JS.setp(retVals, i, 0)
				continue
			targetDamage = self.runEvent("Damage", target, source, effect, targetDamage, true)
			if not (((JS.truthy(targetDamage)) or (JS.seq(targetDamage, 0)))):
				self.debug("damage event failed")
				JS.setp(retVals, i, (null if JS.seq(curDamage, true) else targetDamage))
				continue
		if (not JS.seq(targetDamage, 0)):
			targetDamage = JS.call_fn(self.clampIntRange, self, [targetDamage, 1])
		if (JS.to_num(self.gen) <= 1):
			if (((self.dex.currentMod == "gen1stadium")) or (((not (JS.includes(["recoil", "drain", "leechseed"], JS.getp(effect, "id")))) and ((not (JS.getp(effect, "effectType") == "Status")))))):
				self.lastDamage = targetDamage
		targetDamage = target.damage(targetDamage, source, effect)
		JS.setp(retVals, i, targetDamage)
		if (not JS.seq(targetDamage, 0)):
			target.hurtThisTurn = target.hp
		if ((source) and ((JS.getp(effect, "effectType") == "Move"))):
			source.lastDamage = targetDamage
		var name_: Variant = ("psn" if (JS.getp(effect, "fullname") == "tox") else JS.getp(effect, "fullname"))
		var _sw4: Variant = JS.getp(effect, "id")
		if JS.seq(_sw4, "partiallytrapped"):
			self.add("-damage", target, target.getHealth, ("[from] " + JS.string(JS.getp(JS.getp(JS.getp(target.volatiles, "partiallytrapped"), "sourceEffect"), "fullname"))), "[partiallytrapped]")
		elif JS.seq(_sw4, "powder"):
			self.add("-damage", target, target.getHealth, "[silent]")
		elif JS.seq(_sw4, "confused"):
			self.add("-damage", target, target.getHealth, "[from] confusion")
		else:
			if (((JS.getp(effect, "effectType") == "Move")) or (not (name_))):
				self.add("-damage", target, target.getHealth)
			elif ((source) and ((((not JS.seq(source, target))) or ((JS.getp(effect, "effectType") == "Ability"))))):
				self.add("-damage", target, target.getHealth, ("[from] " + name_), ("[of] " + JS.string(source)))
			else:
				self.add("-damage", target, target.getHealth, ("[from] " + name_))
		if ((JS.truthy(targetDamage)) and ((JS.getp(effect, "effectType") == "Move"))):
			if (((((JS.to_num(self.gen) <= 4)) and (JS.truthy(JS.getp(effect, "drain"))))) and (source)):
				var amount: Variant = JS.call_fn(self.clampIntRange, self, [JS.floor_(JS.div((targetDamage * JS.to_num(JS.getp(JS.getp(effect, "drain"), 0))), JS.getp(JS.getp(effect, "drain"), 1))), 1])
				if (JS.to_num(self.gen) <= 1):
					self.lastDamage = amount
				self.heal(amount, source, target, "drain")
			if (((((JS.to_num(self.gen) > 4)) and (JS.truthy(JS.getp(effect, "drain"))))) and (source)):
				var amount_2: Variant = JS.round_(JS.div((targetDamage * JS.to_num(JS.getp(JS.getp(effect, "drain"), 0))), JS.getp(JS.getp(effect, "drain"), 1)))
				self.heal(amount_2, source, target, "drain")
	if instafaint:
		var _it5: Variant = JS.iter(JS.entries_of(targetArray))
		var _i6: Variant = 0
		while _i6 < _it5.size():
			var _t7: Variant = _it5[_i6]
			var i_2: Variant = JS.getp(_t7, 0)
			var target_2: Variant = JS.getp(_t7, 1)
			_i6 += 1
			if ((not (JS.truthy(JS.getp(retVals, i_2)))) or (not (target_2))):
				continue
			if (JS.to_num(target_2.hp) <= 0):
				var _f8: Variant = func(entry: Variant = null) -> Variant:
					return JS.getp(entry, "target").name
				self.debug(("instafaint: " + JS.join(JS.map(self.faintQueue, _f8), ",")))
				self.resolveFaints({"lastFaintFirst": true})
				if (JS.to_num(self.gen) <= 2):
					target_2.faint()
					if (JS.to_num(self.gen) <= 1):
						self.queue.clear()
	return retVals

func damage(damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null, instafaint: Variant = null) -> Variant:
	if _dyn.has("damage"):
		return JS.call_fn(_dyn["damage"], self, [damage, target, source, effect, instafaint])
	if target == null:
		target = JS.NULL
	if source == null:
		source = JS.NULL
	if effect == null:
		effect = JS.NULL
	if instafaint == null:
		instafaint = false
	if JS.truthy(self.event):
		if not (target):
			target = JS.getp(self.event, "target")
		if not (source):
			source = JS.getp(self.event, "source")
		if not JS.truthy(effect):
			effect = self.effect
	return JS.getp(self.spreadDamage([damage], [target], source, effect, instafaint), 0)

func directDamage(damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if _dyn.has("directDamage"):
		return JS.call_fn(_dyn["directDamage"], self, [damage, target, source, effect])
	if source == null:
		source = JS.NULL
	if effect == null:
		effect = JS.NULL
	if JS.truthy(self.event):
		if not (target):
			target = JS.getp(self.event, "target")
		if not (source):
			source = JS.getp(self.event, "source")
		if not JS.truthy(effect):
			effect = self.effect
	if not (JS.truthy((null if JS.nullish(target) else target.hp))):
		return 0
	if not (JS.truthy(damage)):
		return 0
	damage = JS.call_fn(self.clampIntRange, self, [damage, 1])
	if (((JS.type_of(effect) == "string")) or (not (JS.truthy(effect)))):
		effect = self.dex.conditions.getByID(((effect if (effect) else "")))
	if (((((JS.to_num(self.gen) <= 1)) and ((not (self.dex.currentMod == "gen1stadium"))))) and (JS.includes(["confusion", "jumpkick", "highjumpkick"], JS.getp(effect, "id")))):
		self.lastDamage = damage
		if JS.truthy(JS.getp(target.volatiles, "substitute")):
			var hint: Variant = "In Gen 1, if a Pokemon with a Substitute hurts itself due to confusion or Jump Kick/Hi Jump Kick recoil and the target"
			var foe: Variant = JS.getp(target.side.foe.active, 0)
			if JS.truthy((null if JS.nullish(foe) else JS.getp(foe.volatiles, "substitute"))):
				JS.setp(JS.getp(foe.volatiles, "substitute"), "hp", JS.to_num(JS.getp(JS.getp(foe.volatiles, "substitute"), "hp")) - damage)
				if (JS.to_num(JS.getp(JS.getp(foe.volatiles, "substitute"), "hp")) <= 0):
					foe.removeVolatile("substitute")
					foe.subFainted = true
				else:
					self.add("-activate", foe, "Substitute", "[damage]")
				self.hint((hint + " has a Substitute, the target's Substitute takes the damage."))
				return damage
			else:
				self.hint((hint + " does not have a Substitute there is no damage dealt."))
				return 0
	damage = target.damage(damage, source, effect)
	var _sw1: Variant = JS.getp(effect, "id")
	if JS.seq(_sw1, "strugglerecoil"):
		self.add("-damage", target, target.getHealth, "[from] recoil")
	elif JS.seq(_sw1, "confusion"):
		self.add("-damage", target, target.getHealth, "[from] confusion")
	else:
		self.add("-damage", target, target.getHealth)
	return damage

func heal(damage: Variant = null, target: Variant = null, source: Variant = null, effect: Variant = null) -> Variant:
	if _dyn.has("heal"):
		return JS.call_fn(_dyn["heal"], self, [damage, target, source, effect])
	if source == null:
		source = JS.NULL
	if effect == null:
		effect = JS.NULL
	if JS.truthy(self.event):
		if not (target):
			target = JS.getp(self.event, "target")
		if not (source):
			source = JS.getp(self.event, "source")
		if not JS.truthy(effect):
			effect = self.effect
	if JS.seq(effect, "drain"):
		effect = self.dex.conditions.getByID(effect)
	if ((JS.truthy(damage)) and ((damage <= 1))):
		damage = 1
	damage = JS.call_fn(self.trunc, self, [damage])
	damage = self.runEvent("TryHeal", target, source, effect, damage)
	if not (JS.truthy(damage)):
		return damage
	if not (JS.truthy((null if JS.nullish(target) else target.hp))):
		return false
	if not (target.isActive):
		return false
	if (JS.to_num(target.hp) >= JS.to_num(target.maxhp)):
		return false
	var finalDamage: Variant = target.heal(damage, source, effect)
	var _sw1: Variant = (null if JS.nullish(effect) else JS.getp(effect, "id"))
	var _ft2: Variant = false
	var _cont3: Variant = false
	while true:
		if _ft2 or JS.seq(_sw1, "leechseed") or JS.seq(_sw1, "rest"):
			_ft2 = true
			self.add("-heal", target, target.getHealth, "[silent]")
			break
		if _ft2 or JS.seq(_sw1, "drain"):
			_ft2 = true
			self.add("-heal", target, target.getHealth, "[from] drain", ("[of] " + JS.string(source)))
			break
		if _ft2 or JS.seq(_sw1, "wish"):
			_ft2 = true
			break
		if _ft2 or JS.seq(_sw1, "zpower"):
			_ft2 = true
			self.add("-heal", target, target.getHealth, "[zeffect]")
			break
		if _ft2 or true:
			_ft2 = true
			if not (JS.truthy(effect)):
				break
			if (JS.getp(effect, "effectType") == "Move"):
				self.add("-heal", target, target.getHealth)
			elif ((source) and ((not JS.seq(source, target)))):
				self.add("-heal", target, target.getHealth, ("[from] " + JS.getp(effect, "fullname")), ("[of] " + JS.string(source)))
			else:
				self.add("-heal", target, target.getHealth, ("[from] " + JS.getp(effect, "fullname")))
			break
		break
	if _cont3:
		pass
	self.runEvent("Heal", target, source, effect, finalDamage)
	return finalDamage

func chain(previousMod: Variant = null, nextMod: Variant = null) -> Variant:
	if _dyn.has("chain"):
		return JS.call_fn(_dyn["chain"], self, [previousMod, nextMod])
	if (previousMod is Array):
		previousMod = JS.call_fn(self.trunc, self, [JS.div((JS.to_num(JS.getp(previousMod, 0)) * 4096), JS.getp(previousMod, 1))])
	else:
		previousMod = JS.call_fn(self.trunc, self, [(previousMod * 4096)])
	if (nextMod is Array):
		nextMod = JS.call_fn(self.trunc, self, [JS.div((JS.to_num(JS.getp(nextMod, 0)) * 4096), JS.getp(nextMod, 1))])
	else:
		nextMod = JS.call_fn(self.trunc, self, [(nextMod * 4096)])
	return JS.div((JS.rshift((((previousMod * nextMod) + 2048)), 12)), 4096)

func chainModify(numerator: Variant = null, denominator: Variant = null) -> Variant:
	if _dyn.has("chainModify"):
		return JS.call_fn(_dyn["chainModify"], self, [numerator, denominator])
	if denominator == null:
		denominator = 1
	var previousMod: Variant = JS.call_fn(self.trunc, self, [(JS.to_num(JS.getp(self.event, "modifier")) * 4096)])
	if (numerator is Array):
		denominator = JS.getp(numerator, 1)
		numerator = JS.getp(numerator, 0)
	var nextMod: Variant = JS.call_fn(self.trunc, self, [JS.div((numerator * 4096), denominator)])
	JS.setp(self.event, "modifier", JS.div((JS.rshift((((previousMod * nextMod) + 2048)), 12)), 4096))
	return null

func modify(value: Variant = null, numerator: Variant = null, denominator: Variant = null) -> Variant:
	if _dyn.has("modify"):
		return JS.call_fn(_dyn["modify"], self, [value, numerator, denominator])
	if denominator == null:
		denominator = 1
	if (numerator is Array):
		denominator = JS.getp(numerator, 1)
		numerator = JS.getp(numerator, 0)
	var tr_: Variant = self.trunc
	var modifier: Variant = JS.invoke(tr_, [JS.div((numerator * 4096), denominator)])
	return JS.invoke(tr_, [JS.div((((JS.invoke(tr_, [(value * modifier)]) + 2048) - 1)), 4096)])

func spreadModify(baseStats: Variant = null, set_: Variant = null) -> Variant:
	if _dyn.has("spreadModify"):
		return JS.call_fn(_dyn["spreadModify"], self, [baseStats, set_])
	var modStats: Variant = {"hp": 0, "atk": 0, "def": 0, "spa": 0, "spd": 0, "spe": 0}
	for _k1: Variant in JS.keys(baseStats):
		var statName: Variant = _k1
		JS.setp(modStats, statName, self.statModify(baseStats, set_, statName))
	return modStats

func statModify(baseStats: Variant = null, set_: Variant = null, statName: Variant = null) -> Variant:
	if _dyn.has("statModify"):
		return JS.call_fn(_dyn["statModify"], self, [baseStats, set_, statName])
	var tr_: Variant = self.trunc
	var stat: Variant = JS.getp(baseStats, statName)
	if (statName == "hp"):
		return JS.invoke(tr_, [(JS.div((JS.invoke(tr_, [((JS.add((2 * stat), JS.getp(JS.getp(set_, "ivs"), statName)) + JS.invoke(tr_, [JS.div(JS.getp(JS.getp(set_, "evs"), statName), 4)])) + 100)]) * JS.getp(set_, "level")), 100) + 10)])
	stat = JS.invoke(tr_, [(JS.div((JS.invoke(tr_, [(JS.add((2 * stat), JS.getp(JS.getp(set_, "ivs"), statName)) + JS.invoke(tr_, [JS.div(JS.getp(JS.getp(set_, "evs"), statName), 4)]))]) * JS.getp(set_, "level")), 100) + 5)])
	var nature: Variant = self.dex.natures.get_(JS.getp(set_, "nature"))
	if JS.seq(JS.getp(nature, "plus"), statName):
		stat = (JS.min_(stat, 595) if JS.call_method(self.ruleTable, "has", ["overflowstatmod"]) else stat)
		stat = JS.invoke(tr_, [JS.div(JS.invoke(tr_, [(stat * 110), 16]), 100)])
	elif JS.seq(JS.getp(nature, "minus"), statName):
		stat = (JS.min_(stat, 728) if JS.call_method(self.ruleTable, "has", ["overflowstatmod"]) else stat)
		stat = JS.invoke(tr_, [JS.div(JS.invoke(tr_, [(stat * 90), 16]), 100)])
	return stat

func calculatePP(move: Variant = null, ppUps: Variant = null) -> Variant:
	if _dyn.has("calculatePP"):
		return JS.call_fn(_dyn["calculatePP"], self, [move, ppUps])
	if ppUps == null:
		ppUps = 3
	if JS.getp(move, "noPPBoosts"):
		return JS.getp(move, "pp")
	var pp: Variant = JS.div((JS.getp(move, "pp") * ((5 + ppUps))), 5)
	if (((JS.to_num(self.gen) <= 2)) and (JS.seq(JS.getp(move, "pp"), 40))):
		pp = pp - ppUps
	return pp

func finalModify(relayVar: Variant = null) -> Variant:
	if _dyn.has("finalModify"):
		return JS.call_fn(_dyn["finalModify"], self, [relayVar])
	relayVar = self.modify(relayVar, JS.getp(self.event, "modifier"))
	JS.setp(self.event, "modifier", 1)
	return relayVar

func getCategory(move: Variant = null) -> Variant:
	if _dyn.has("getCategory"):
		return JS.call_fn(_dyn["getCategory"], self, [move])
	var _t1: Variant = JS.getp(self.dex.moves.get_(move), "category")
	return (_t1 if (_t1) else "Physical")

func randomizer(baseDamage: Variant = null) -> Variant:
	if _dyn.has("randomizer"):
		return JS.call_fn(_dyn["randomizer"], self, [baseDamage])
	var tr_: Variant = self.trunc
	return JS.invoke(tr_, [JS.div(JS.invoke(tr_, [(baseDamage * ((100 - self.random(16))))]), 100)])

func validTargetLoc(targetLoc: Variant = null, source: Variant = null, targetType: Variant = null) -> Variant:
	if _dyn.has("validTargetLoc"):
		return JS.call_fn(_dyn["validTargetLoc"], self, [targetLoc, source, targetType])
	if JS.seq(targetLoc, 0):
		return true
	var numSlots: Variant = self.activePerHalf
	var sourceLoc: Variant = source.getLocOf(source)
	if (JS.num(abs(targetLoc)) > numSlots):
		return false
	var isSelf: Variant = (JS.seq(sourceLoc, targetLoc))
	var isFoe: Variant = (((not isSelf) if (self.gameType == "freeforall") else (targetLoc > 0)))
	var acrossFromTargetLoc: Variant = (-(((numSlots + 1) - targetLoc)))
	var isAdjacent: Variant = (((JS.num(abs((acrossFromTargetLoc - sourceLoc))) <= 1) if (targetLoc > 0) else JS.seq(JS.num(abs((targetLoc - sourceLoc))), 1)))
	if (((self.gameType == "freeforall")) and ((targetType == "adjacentAlly"))):
		return isAdjacent
	var _sw1: Variant = targetType
	if JS.seq(_sw1, "randomNormal") or JS.seq(_sw1, "scripted") or JS.seq(_sw1, "normal"):
		return isAdjacent
	elif JS.seq(_sw1, "adjacentAlly"):
		return ((isAdjacent) and (not (isFoe)))
	elif JS.seq(_sw1, "adjacentAllyOrSelf"):
		return ((((isAdjacent) and (not (isFoe)))) or (isSelf))
	elif JS.seq(_sw1, "adjacentFoe"):
		return ((isAdjacent) and (isFoe))
	elif JS.seq(_sw1, "any"):
		return (not isSelf)
	return false

func validTarget(target: Variant = null, source: Variant = null, targetType: Variant = null) -> Variant:
	if _dyn.has("validTarget"):
		return JS.call_fn(_dyn["validTarget"], self, [target, source, targetType])
	return self.validTargetLoc(source.getLocOf(target), source, targetType)

func getTarget(pokemon: Variant = null, move: Variant = null, targetLoc: Variant = null, originalTarget: Variant = null) -> Variant:
	if _dyn.has("getTarget"):
		return JS.call_fn(_dyn["getTarget"], self, [pokemon, move, targetLoc, originalTarget])
	move = self.dex.moves.get_(move)
	var tracksTarget: Variant = JS.getp(move, "tracksTarget")
	if pokemon.hasAbility(["stalwart", "propellertail"]):
		tracksTarget = true
	if ((tracksTarget) and ((null if JS.nullish(originalTarget) else originalTarget.isActive))):
		return originalTarget
	if JS.getp(move, "smartTarget"):
		var curTarget: Variant = pokemon.getAtLoc(targetLoc)
		return (curTarget if ((curTarget) and (not (curTarget.fainted))) else self.getRandomTarget(pokemon, move))
	var selfLoc: Variant = pokemon.getLocOf(pokemon)
	if ((((((((JS.includes(["adjacentAlly", "any", "normal"], JS.getp(move, "target"))) and (JS.seq(targetLoc, selfLoc)))) and (not (JS.truthy(JS.getp(pokemon.volatiles, "twoturnmove")))))) and (not (JS.truthy(JS.getp(pokemon.volatiles, "iceball")))))) and (not (JS.truthy(JS.getp(pokemon.volatiles, "rollout"))))):
		return (pokemon if JS.truthy(JS.getp(JS.getp(move, "flags"), "futuremove")) else JS.NULL)
	if (((not (JS.getp(move, "target") == "randomNormal"))) and (self.validTargetLoc(targetLoc, pokemon, JS.getp(move, "target")))):
		var target: Variant = pokemon.getAtLoc(targetLoc)
		if (null if JS.nullish(target) else target.fainted):
			if (self.gameType == "freeforall"):
				return target
			if target.isAlly(pokemon):
				if (((JS.getp(move, "target") == "adjacentAllyOrSelf")) and ((not JS.seq(self.gen, 5)))):
					return pokemon
				return target
		if ((target) and (not (target.fainted))):
			return target
	return self.getRandomTarget(pokemon, move)

func getRandomTarget(pokemon: Variant = null, move: Variant = null) -> Variant:
	if _dyn.has("getRandomTarget"):
		return JS.call_fn(_dyn["getRandomTarget"], self, [pokemon, move])
	move = self.dex.moves.get_(move)
	if JS.includes(["self", "all", "allySide", "allyTeam", "adjacentAllyOrSelf"], JS.getp(move, "target")):
		return pokemon
	elif (JS.getp(move, "target") == "adjacentAlly"):
		if (self.gameType == "singles"):
			return JS.NULL
		var adjacentAllies: Variant = pokemon.adjacentAllies()
		return (self.sample(adjacentAllies) if JS.truthy(adjacentAllies.size()) else JS.NULL)
	if (self.gameType == "singles"):
		return JS.getp(pokemon.side.foe.active, 0)
	if (JS.to_num(self.activePerHalf) > 2):
		if (((((JS.getp(move, "target") == "adjacentFoe")) or ((JS.getp(move, "target") == "normal")))) or ((JS.getp(move, "target") == "randomNormal"))):
			var adjacentFoes: Variant = pokemon.adjacentFoes()
			if JS.truthy(adjacentFoes.size()):
				return self.sample(adjacentFoes)
			return JS.getp(pokemon.side.foe.active, ((pokemon.side.foe.active.size() - 1) - pokemon.position))
	var _t1: Variant = pokemon.side.randomFoe()
	return (_t1 if (_t1) else JS.getp(pokemon.side.foe.active, 0))

func checkFainted() -> Variant:
	if _dyn.has("checkFainted"):
		return JS.call_fn(_dyn["checkFainted"], self, [])
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		if not (JS.truthy(self.canSwitch(side))):
			continue
		var _it3: Variant = side.active
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var pokemon: Variant = _it3[_i4]
			_i4 += 1
			if pokemon.fainted:
				pokemon.status = "fnt"
				pokemon.switchFlag = true
	return null

func resolveFaints(_p1: Variant = null) -> Variant:
	if _dyn.has("resolveFaints"):
		return JS.call_fn(_dyn["resolveFaints"], self, [_p1])
	if _p1 == null:
		_p1 = {}
	var lastFaintFirst: Variant = JS.getp(_p1, "lastFaintFirst")
	if lastFaintFirst == null: lastFaintFirst = false
	var checkWinIfNoFaints: Variant = JS.getp(_p1, "checkWinIfNoFaints")
	if checkWinIfNoFaints == null: checkWinIfNoFaints = false
	var checkWin: Variant = JS.getp(_p1, "checkWin")
	if checkWin == null: checkWin = true
	if self.ended:
		return null
	var _f2: Variant = func(pokemon: Variant = null) -> Variant:
		return (JS.type_of(pokemon.switchFlag) == "string")
	if (((JS.to_num(self.gen) <= 4)) and (JS.some(self.getAllActive(), _f2))):
		var pokemon_2: Variant = self.activePokemon
		var _f4: Variant = func(side: Variant = null) -> Variant:
			var _f3: Variant = func(foe: Variant = null) -> Variant:
				return (not JS.truthy(foe.hp))
			return ((side.hasAlly(pokemon_2)) or (JS.every(side.pokemon, _f3)))
		if ((((not (JS.truthy((null if JS.nullish(pokemon_2) else pokemon_2.hp)))) or ((not JS.seq((null if JS.nullish(self.activeMove) else JS.getp(self.activeMove, "id")), pokemon_2.switchFlag))))) or (not (JS.every(self.sides, _f4)))):
			return false
	var length: Variant = self.faintQueue.size()
	if not (JS.truthy(length)):
		if ((checkWinIfNoFaints) and (self.checkWin())):
			return true
		return false
	if lastFaintFirst:
		JS.unshift(self.faintQueue, [JS.getp(self.faintQueue, (self.faintQueue.size() - 1))])
		self.faintQueue.pop_back()
	var faintQueueLeft: Variant = null
	var faintData: Variant = null
	while JS.truthy(self.faintQueue.size()):
		faintQueueLeft = self.faintQueue.size()
		faintData = self.faintQueue.pop_front()
		var pokemon_3: Variant = JS.getp(faintData, "target")
		if ((not (pokemon_3.fainted)) and (JS.truthy(self.runEvent("BeforeFaint", pokemon_3, JS.getp(faintData, "source"), JS.getp(faintData, "effect"))))):
			var illusion: Variant = pokemon_3.illusion
			if (((JS.to_num(self.gen) <= 4)) and (not (JS.getp(faintData, "faintEventDone")))):
				self.runEvent("Faint", pokemon_3, JS.getp(faintData, "source"), JS.getp(faintData, "effect"))
			self.add("faint", pokemon_3)
			if JS.truthy(pokemon_3.side.pokemonLeft):
				pokemon_3.side.pokemonLeft = JS.to_num(pokemon_3.side.pokemonLeft) - 1
			if (JS.to_num(pokemon_3.side.totalFainted) < 100):
				pokemon_3.side.totalFainted = JS.to_num(pokemon_3.side.totalFainted) + 1
			if (((JS.to_num(self.gen) >= 5)) and (not (JS.getp(faintData, "faintEventDone")))):
				self.runEvent("Faint", pokemon_3, JS.getp(faintData, "source"), JS.getp(faintData, "effect"))
			self.singleEvent("End", pokemon_3.getAbility(), pokemon_3.abilityState, pokemon_3)
			self.singleEvent("End", pokemon_3.getItem(), pokemon_3.itemState, pokemon_3)
			if ((pokemon_3.formeRegression) and (not (pokemon_3.transformed))):
				pokemon_3.baseSpecies = self.dex.species.get_((JS.getp(pokemon_3.set_, "species") if (JS.getp(pokemon_3.set_, "species")) else JS.getp(pokemon_3.set_, "name")))
				pokemon_3.baseAbility = JS.invoke(PSDexMod.toID, [JS.getp(pokemon_3.set_, "ability")])
			pokemon_3.clearVolatile(false)
			pokemon_3.fainted = true
			pokemon_3.illusion = JS.NULL
			pokemon_3.isActive = false
			pokemon_3.isStarted = false
			JS.del(pokemon_3, "terastallized")
			if pokemon_3.formeRegression:
				pokemon_3.details = pokemon_3.getUpdatedDetails()
				if not (illusion):
					self.add("detailschange", pokemon_3, pokemon_3.details, "[silent]")
				pokemon_3.updateMaxHp()
				pokemon_3.formeRegression = false
			pokemon_3.side.faintedThisTurn = pokemon_3
			if (self.faintQueue.size() >= faintQueueLeft):
				if ((pokemon_3.pursuitActivated) and ((JS.to_num(self.gen) <= 2))):
					break
				if not (((pokemon_3.pursuitActivated) and ((JS.to_num(self.gen) <= 4)))):
					checkWin = true
	if (JS.to_num(self.gen) <= 1):
		self.queue.clear()
	elif (((JS.to_num(self.gen) <= 3)) and ((self.gameType == "singles"))):
		var _it5: Variant = self.getAllActive()
		var _i6: Variant = 0
		while _i6 < _it5.size():
			var pokemon_4: Variant = _it5[_i6]
			_i6 += 1
			if (JS.to_num(self.gen) <= 2):
				self.queue.cancelMove(pokemon_4)
			else:
				self.queue.cancelAction(pokemon_4)
	if ((checkWin) and (self.checkWin(faintData))):
		return true
	if ((JS.truthy(faintData)) and (JS.truthy(length))):
		self.runEvent("AfterFaint", JS.getp(faintData, "target"), JS.getp(faintData, "source"), JS.getp(faintData, "effect"), length)
	return false

func checkWin(faintData: Variant = null) -> Variant:
	if _dyn.has("checkWin"):
		return JS.call_fn(_dyn["checkWin"], self, [faintData])
	var _f1: Variant = func(side: Variant = null) -> Variant:
		return (not JS.truthy(side.pokemonLeft))
	if JS.every(self.sides, _f1):
		self.win((JS.getp(faintData, "target").side if ((JS.truthy(faintData)) and ((JS.to_num(self.gen) > 4))) else JS.NULL))
		return true
	var _it2: Variant = self.sides
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var side_2: Variant = _it2[_i3]
		_i3 += 1
		if not (JS.truthy(side_2.foePokemonLeft())):
			self.win(side_2)
			return true
	return null

func getActionSpeed(action: Variant = null) -> Variant:
	if _dyn.has("getActionSpeed"):
		return JS.call_fn(_dyn["getActionSpeed"], self, [action])
	if JS.seq(JS.getp(action, "choice"), "move"):
		var move: Variant = JS.getp(action, "move")
		if JS.truthy(JS.getp(action, "zmove")):
			var zMoveName: Variant = self.actions.getZMove(JS.getp(action, "move"), JS.getp(action, "pokemon"), true)
			if zMoveName:
				var zMove: Variant = self.dex.getActiveMove(zMoveName)
				if ((JS.getp(zMove, "exists")) and (JS.getp(zMove, "isZ"))):
					move = zMove
		if JS.truthy(JS.getp(action, "maxMove")):
			var maxMoveName: Variant = self.actions.getMaxMove(JS.getp(action, "maxMove"), JS.getp(action, "pokemon"))
			if JS.truthy(maxMoveName):
				var maxMove: Variant = self.actions.getActiveMaxMove(JS.getp(action, "move"), JS.getp(action, "pokemon"))
				if ((JS.getp(maxMove, "exists")) and (JS.getp(maxMove, "isMax"))):
					move = maxMove
		var priority: Variant = JS.getp(self.dex.moves.get_(JS.getp(move, "id")), "priority")
		var target: Variant = self.getTarget(JS.getp(action, "pokemon"), JS.getp(action, "move"), JS.getp(action, "targetLoc"))
		priority = self.singleEvent("ModifyPriority", move, JS.NULL, JS.getp(action, "pokemon"), target, JS.NULL, priority)
		priority = self.runEvent("ModifyPriority", JS.getp(action, "pokemon"), target, move, priority)
		JS.setp(action, "priority", JS.add(priority, JS.getp(action, "fractionalPriority")))
		if (JS.to_num(self.gen) > 5):
			JS.setp(JS.getp(action, "move"), "priority", priority)
	if not (JS.truthy(JS.getp(action, "pokemon"))):
		JS.setp(action, "speed", 1)
	else:
		if (((((JS.to_num(self.gen) <= 4)) and (JS.seq(JS.getp(action, "choice"), "move")))) and ((JS.to_num(JS.getp(action, "fractionalPriority")) < 0))):
			JS.setp(action, "speed", (-JS.to_num(JS.call_method(JS.getp(action, "pokemon"), "getStat", ["spe", false, false]))))
		else:
			JS.setp(action, "speed", JS.call_method(JS.getp(action, "pokemon"), "getActionSpeed", []))
	return null

func runAction(action: Variant = null) -> Variant:
	if _dyn.has("runAction"):
		return JS.call_fn(_dyn["runAction"], self, [action])
	var pokemonOriginalHP: Variant = (null if JS.nullish(JS.getp(action, "pokemon")) else JS.getp(action, "pokemon").hp)
	var residualPokemon: Variant = []
	var _sw1: Variant = JS.getp(action, "choice")
	var _ft2: Variant = false
	var _cont3: Variant = false
	while true:
		if _ft2 or JS.seq(_sw1, "start"):
			_ft2 = true
			if true:
				var _it4: Variant = self.sides
				var _i5: Variant = 0
				while _i5 < _it4.size():
					var side: Variant = _it4[_i5]
					_i5 += 1
					if JS.truthy(side.pokemonLeft):
						side.pokemonLeft = side.pokemon.size()
					self.add("teamsize", side.id, side.pokemon.size())
				self.add("start")
				var _it6: Variant = self.getAllPokemon()
				var _i7: Variant = 0
				while _i7 < _it6.size():
					var pokemon: Variant = _it6[_i7]
					_i7 += 1
					self.singleEvent("BattleStart", self.dex.conditions.getByID(JS.getp(pokemon.species, "id")), pokemon.speciesState, pokemon)
				(null if JS.nullish(JS.getp(self.format, "onBattleStart")) else JS.call_fn(JS.getp(self.format, "onBattleStart"), self, []))
				var _it8: Variant = JS.iter(JS.call_method(self.ruleTable, "keys", []))
				var _i9: Variant = 0
				while _i9 < _it8.size():
					var rule: Variant = _it8[_i9]
					_i9 += 1
					if "+*-!".contains(JS.char_at(rule, 0)):
						continue
					var subFormat: Variant = self.dex.formats.get_(rule)
					(null if JS.nullish(JS.getp(subFormat, "onBattleStart")) else JS.call_fn(JS.getp(subFormat, "onBattleStart"), self, []))
				var _it10: Variant = self.sides
				var _i11: Variant = 0
				while _i11 < _it10.size():
					var side_2: Variant = _it10[_i11]
					_i11 += 1
					var i: Variant = 0
					while (i < side_2.active.size()):
						if not (JS.truthy(side_2.pokemonLeft)):
							JS.setp(side_2.active, i, JS.getp(side_2.pokemon, i))
							JS.getp(side_2.active, i).fainted = true
							JS.getp(side_2.active, i).hp = 0
						else:
							self.actions.switchIn(JS.getp(side_2.pokemon, i), i)
						i = i + 1
				self.midTurn = true
				break
		if _ft2 or JS.seq(_sw1, "move"):
			_ft2 = true
			if not (JS.getp(action, "pokemon").isActive):
				return false
			if JS.getp(action, "pokemon").fainted:
				return false
			self.actions.runMove(JS.getp(action, "move"), JS.getp(action, "pokemon"), JS.getp(action, "targetLoc"), {"sourceEffect": JS.getp(action, "sourceEffect"), "zMove": JS.getp(action, "zmove"), "maxMove": JS.getp(action, "maxMove"), "originalTarget": JS.getp(action, "originalTarget")})
			break
		if _ft2 or JS.seq(_sw1, "megaEvo"):
			_ft2 = true
			self.actions.runMegaEvo(JS.getp(action, "pokemon"))
			break
		if _ft2 or JS.seq(_sw1, "megaEvoX"):
			_ft2 = true
			(null if JS.nullish(self.actions.runMegaEvoX) else JS.call_fn(self.actions.runMegaEvoX, self.actions, [JS.getp(action, "pokemon")]))
			break
		if _ft2 or JS.seq(_sw1, "megaEvoY"):
			_ft2 = true
			(null if JS.nullish(self.actions.runMegaEvoY) else JS.call_fn(self.actions.runMegaEvoY, self.actions, [JS.getp(action, "pokemon")]))
			break
		if _ft2 or JS.seq(_sw1, "runDynamax"):
			_ft2 = true
			JS.getp(action, "pokemon").addVolatile("dynamax")
			JS.getp(action, "pokemon").side.dynamaxUsed = true
			if JS.getp(action, "pokemon").side.allySide:
				JS.getp(action, "pokemon").side.allySide.dynamaxUsed = true
			break
		if _ft2 or JS.seq(_sw1, "terastallize"):
			_ft2 = true
			self.actions.terastallize(JS.getp(action, "pokemon"))
			break
		if _ft2 or JS.seq(_sw1, "beforeTurnMove"):
			_ft2 = true
			if not (JS.getp(action, "pokemon").isActive):
				return false
			if JS.getp(action, "pokemon").fainted:
				return false
			self.debug(("before turn callback: " + JS.string(JS.getp(JS.getp(action, "move"), "id"))))
			var target: Variant = self.getTarget(JS.getp(action, "pokemon"), JS.getp(action, "move"), JS.getp(action, "targetLoc"))
			if not (target):
				return false
			if not (JS.truthy(JS.getp(JS.getp(action, "move"), "beforeTurnCallback"))):
				JS.throw_error(JS.error("beforeTurnMove has no beforeTurnCallback", "Error"))
				return null
			JS.call_fn(JS.getp(JS.getp(action, "move"), "beforeTurnCallback"), self, [JS.getp(action, "pokemon"), target])
			break
		if _ft2 or JS.seq(_sw1, "priorityChargeMove"):
			_ft2 = true
			if not (JS.getp(action, "pokemon").isActive):
				return false
			if JS.getp(action, "pokemon").fainted:
				return false
			self.debug(("priority charge callback: " + JS.string(JS.getp(JS.getp(action, "move"), "id"))))
			if not (JS.truthy(JS.getp(JS.getp(action, "move"), "priorityChargeCallback"))):
				JS.throw_error(JS.error("priorityChargeMove has no priorityChargeCallback", "Error"))
				return null
			JS.call_fn(JS.getp(JS.getp(action, "move"), "priorityChargeCallback"), self, [JS.getp(action, "pokemon")])
			break
		if _ft2 or JS.seq(_sw1, "event"):
			_ft2 = true
			self.runEvent(JS.getp(action, "event"), JS.getp(action, "pokemon"))
			break
		if _ft2 or JS.seq(_sw1, "team"):
			_ft2 = true
			if JS.seq(JS.getp(action, "index"), 0):
				JS.getp(action, "pokemon").side.pokemon = []
			JS.getp(action, "pokemon").side.pokemon.append(JS.getp(action, "pokemon"))
			JS.getp(action, "pokemon").position = JS.getp(action, "index")
			return null
		if _ft2 or JS.seq(_sw1, "pass"):
			_ft2 = true
			return null
		if _ft2 or JS.seq(_sw1, "instaswitch") or JS.seq(_sw1, "switch"):
			_ft2 = true
			if (((JS.getp(action, "choice") == "switch")) and (JS.truthy(JS.getp(action, "pokemon").status))):
				self.singleEvent("CheckShow", self.dex.abilities.getByID("naturalcure"), JS.NULL, JS.getp(action, "pokemon"))
			self.actions.switchIn(JS.getp(action, "target"), JS.getp(action, "pokemon").position, JS.getp(action, "sourceEffect"))
			break
		if _ft2 or JS.seq(_sw1, "revivalblessing"):
			_ft2 = true
			JS.getp(action, "pokemon").side.pokemonLeft = JS.to_num(JS.getp(action, "pokemon").side.pokemonLeft) + 1
			if (JS.to_num(JS.getp(action, "target").position) < JS.getp(action, "pokemon").side.active.size()):
				self.queue.addChoice({"choice": "instaswitch", "pokemon": JS.getp(action, "target"), "target": JS.getp(action, "target")})
			JS.getp(action, "target").fainted = false
			JS.getp(action, "target").faintQueued = false
			JS.getp(action, "target").subFainted = false
			JS.getp(action, "target").status = ""
			JS.getp(action, "target").hp = 1
			JS.getp(action, "target").sethp(JS.div(JS.getp(action, "target").maxhp, 2))
			self.add("-heal", JS.getp(action, "target"), JS.getp(action, "target").getHealth, "[from] move: Revival Blessing")
			JS.getp(action, "pokemon").side.removeSlotCondition(JS.getp(action, "pokemon"), "revivalblessing")
			break
		if _ft2 or JS.seq(_sw1, "runSwitch"):
			_ft2 = true
			self.actions.runSwitch(JS.getp(action, "pokemon"))
			break
		if _ft2 or JS.seq(_sw1, "shift"):
			_ft2 = true
			if not (JS.getp(action, "pokemon").isActive):
				return false
			if JS.getp(action, "pokemon").fainted:
				return false
			self.swapPosition(JS.getp(action, "pokemon"), 1)
			break
		if _ft2 or JS.seq(_sw1, "beforeTurn"):
			_ft2 = true
			self.eachEvent("BeforeTurn")
			break
		if _ft2 or JS.seq(_sw1, "residual"):
			_ft2 = true
			self.add("")
			self.clearActiveMove(true)
			self.updateSpeed()
			var _f12: Variant = func(pokemon_2: Variant = null) -> Variant:
				return [pokemon_2, pokemon_2.hp]
			residualPokemon = JS.map(self.getAllActive(), _f12)
			self.fieldEvent("Residual")
			if not (self.ended):
				self.add("upkeep")
			break
		break
	if _cont3:
		pass
	if (JS.to_num(self.gen) <= 4):
		self.clearActiveMove()
	var _it13: Variant = self.sides
	var _i14: Variant = 0
	while _i14 < _it13.size():
		var side_3: Variant = _it13[_i14]
		_i14 += 1
		var _it15: Variant = side_3.active
		var _i16: Variant = 0
		while _i16 < _it15.size():
			var pokemon_3: Variant = _it15[_i16]
			_i16 += 1
			if pokemon_3.forceSwitchFlag:
				if JS.truthy(pokemon_3.hp):
					self.actions.dragIn(pokemon_3.side, pokemon_3.position)
				pokemon_3.forceSwitchFlag = false
	if (JS.to_num(self.gen) > 4):
		self.clearActiveMove()
	var nextAction: Variant = self.queue.peek()
	var isSwitch: Variant = JS.includes(["switch", "instaswitch"], JS.getp(action, "choice"))
	var deferFaintsUntilAfterSwitches: Variant = ((((((JS.seq(self.gen, 2)) and (isSwitch))) and (not (not (JS.truthy(nextAction)))))) and (JS.includes(["switch", "instaswitch"], JS.getp(nextAction, "choice"))))
	if not (deferFaintsUntilAfterSwitches):
		var deferWinForReplacementBatch: Variant = ((((JS.seq(self.gen, 4)) and ((JS.getp(action, "choice") == "instaswitch")))) and (JS.seq((null if JS.nullish(nextAction) else JS.getp(nextAction, "choice")), "instaswitch")))
		var deferWinForPivotAbility: Variant = ((((((JS.seq(self.gen, 4)) and ((JS.getp(action, "choice") == "instaswitch")))) and (not (not (JS.truthy(JS.getp(action, "sourceEffect"))))))) and (JS.seq((null if JS.nullish(nextAction) else JS.getp(nextAction, "choice")), "runSwitch")))
		var checkWin: Variant = (not ((deferWinForReplacementBatch) or (deferWinForPivotAbility)))
		self.resolveFaints({"checkWinIfNoFaints": checkWin, "checkWin": checkWin})
	if self.ended:
		return true
	nextAction = self.queue.peek()
	var checkFaintedAfterSwitch: Variant = ((JS.seq(self.gen, 3)) and (isSwitch))
	var checkFaintedAfterMoves: Variant = (((((JS.to_num(self.gen) <= 3)) and (not (not (JS.truthy(nextAction)))))) and (JS.includes(["move", "residual"], JS.getp(nextAction, "choice"))))
	var _t18: Variant = ((((((JS.seq(self.gen, 4)) and ((JS.getp(action, "choice") == "instaswitch")))) and (not (not (JS.truthy(nextAction)))))) and ((not (JS.getp(nextAction, "choice") == "instaswitch"))))
	if _t18:
		var _t17: Variant = self.queue.peek(true)
		_t18 = JS.seq((null if JS.nullish(_t17) else JS.getp(_t17, "choice")), "runSwitch")
	var replacementBatchFinished: Variant = _t18
	if ((((((not (JS.truthy(nextAction))) or (checkFaintedAfterSwitch))) or (checkFaintedAfterMoves))) or (replacementBatchFinished)):
		self.checkFainted()
	elif ((JS.includes(["megaEvo", "megaEvoX", "megaEvoY"], JS.getp(action, "choice"))) and (JS.seq(self.gen, 7))):
		self.eachEvent("Update")
		var _it19: Variant = JS.iter(JS.entries_of(self.queue.list))
		var _i20: Variant = 0
		while _i20 < _it19.size():
			var _t21: Variant = _it19[_i20]
			var i_2: Variant = JS.getp(_t21, 0)
			var queuedAction: Variant = JS.getp(_t21, 1)
			_i20 += 1
			if ((JS.seq(JS.getp(queuedAction, "pokemon"), JS.getp(action, "pokemon"))) and ((JS.getp(queuedAction, "choice") == "move"))):
				JS.splice(self.queue.list, i_2, 1, [])
				JS.setp(queuedAction, "mega", "done")
				self.queue.insertChoice(queuedAction, true)
				break
		return false
	if (((((JS.to_num(self.gen) >= 5)) and ((not (JS.getp(action, "choice") == "start"))))) and ((not JS.seq((null if JS.nullish(nextAction) else JS.getp(nextAction, "choice")), "instaswitch")))):
		self.eachEvent("Update")
		var _it22: Variant = residualPokemon
		var _i23: Variant = 0
		while _i23 < _it22.size():
			var _t24: Variant = _it22[_i23]
			var pokemon_4: Variant = JS.getp(_t24, 0)
			var originalHP: Variant = JS.getp(_t24, 1)
			_i23 += 1
			self.runEvent("EmergencyExit", pokemon_4, null, null, originalHP)
	if (JS.getp(action, "choice") == "runSwitch"):
		self.runEvent("EmergencyExit", JS.getp(action, "pokemon"), null, null, pokemonOriginalHP)
	var _f26: Variant = func(side_4: Variant = null) -> Variant:
		var _f25: Variant = func(pokemon_5: Variant = null) -> Variant:
			return ((pokemon_5) and (not (not (JS.truthy(pokemon_5.switchFlag)))))
		return JS.some(side_4.active, _f25)
	var switches: Variant = JS.map(self.sides, _f26)
	var i_3: Variant = 0
	while (i_3 < self.sides.size()):
		var reviveSwitch: Variant = false
		if ((JS.getp(switches, i_3)) and (not (JS.truthy(self.canSwitch(JS.getp(self.sides, i_3)))))):
			var _it27: Variant = JS.getp(self.sides, i_3).active
			var _i28: Variant = 0
			while _i28 < _it27.size():
				var pokemon_6: Variant = _it27[_i28]
				_i28 += 1
				if JS.truthy(JS.getp(JS.getp(JS.getp(self.sides, i_3).slotConditions, pokemon_6.position), "revivalblessing")):
					reviveSwitch = true
					continue
				pokemon_6.switchFlag = false
			if not (reviveSwitch):
				JS.setp(switches, i_3, false)
		elif JS.getp(switches, i_3):
			var _it29: Variant = JS.getp(self.sides, i_3).active
			var _i30: Variant = 0
			while _i30 < _it29.size():
				var pokemon_7: Variant = _it29[_i30]
				_i30 += 1
				if ((((JS.truthy(pokemon_7.hp)) and (JS.truthy(pokemon_7.switchFlag)))) and ((not JS.seq(pokemon_7.switchFlag, "revivalblessing")))):
					self.actions.runPursuitActivation(pokemon_7)
					if self.ended:
						return true
					if pokemon_7.fainted:
						var _f31: Variant = func(sidePokemon: Variant = null) -> Variant:
							return ((sidePokemon) and (not (not (JS.truthy(sidePokemon.switchFlag)))))
						JS.setp(switches, i_3, JS.some(JS.getp(self.sides, i_3).active, _f31))
		i_3 = i_3 + 1
	var _it32: Variant = switches
	var _i33: Variant = 0
	while _i33 < _it32.size():
		var playerSwitch: Variant = _it32[_i33]
		_i33 += 1
		if playerSwitch:
			self.makeRequest("switch")
			return true
	if (((((JS.to_num(self.gen) < 5)) and ((not (JS.getp(action, "choice") == "start"))))) and (not (isSwitch))):
		self.eachEvent("Update")
	nextAction = self.queue.peek()
	if (((((JS.to_num(self.gen) >= 8)) and (JS.truthy(nextAction)))) and (JS.includes(["move", "runDynamax"], JS.getp(nextAction, "choice")))):
		self.updateSpeed()
		var _it34: Variant = self.queue.list
		var _i35: Variant = 0
		while _i35 < _it34.size():
			var queueAction: Variant = _it34[_i35]
			_i35 += 1
			if JS.getp(queueAction, "pokemon"):
				self.getActionSpeed(queueAction)
		self.queue.sort()
	return false

func turnLoop() -> Variant:
	if _dyn.has("turnLoop"):
		return JS.call_fn(_dyn["turnLoop"], self, [])
	self.add("")
	self.add("t:", JS.floor_(JS.div(Time.get_unix_time_from_system() * 1000.0, 1000)))
	if self.requestState:
		self.requestState = ""
	if not (self.midTurn):
		self.queue.insertChoice({"choice": "beforeTurn"})
		self.queue.addChoice({"choice": "residual"})
		self.midTurn = true
	var action: Variant = null
	while true:
		action = self.queue.shift()
		if not (JS.truthy(action)):
			break
		self.runAction(action)
		if ((self.requestState) or (self.ended)):
			return null
	self.endTurn()
	self.midTurn = false
	self.queue.clear()
	return null

func choose(sideid: Variant = null, input: Variant = null) -> Variant:
	if _dyn.has("choose"):
		return JS.call_fn(_dyn["choose"], self, [sideid, input])
	var side: Variant = self.getSide(sideid)
	if not (side.choose(input)):
		if not (JS.getp(side.choice, "error")):
			side.emitChoiceError(("Unknown error for choice: " + input + ". If you're not using a custom client, please report this as a bug."))
		return false
	if not (side.isChoiceDone()):
		side.emitChoiceError(("Incomplete choice: " + input + " - missing other pokemon"))
		return false
	if self.allChoicesDone():
		self.commitChoices()
	return true

func makeChoices(...inputs: Array) -> Variant:
	if _dyn.has("makeChoices"):
		return JS.call_fn(_dyn["makeChoices"], self, [] + inputs)
	if JS.truthy(inputs.size()):
		var _it1: Variant = JS.iter(JS.entries_of(inputs))
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var _t3: Variant = _it1[_i2]
			var i: Variant = JS.getp(_t3, 0)
			var input: Variant = JS.getp(_t3, 1)
			_i2 += 1
			if input:
				JS.getp(self.sides, i).choose(input)
	else:
		var _it4: Variant = self.sides
		var _i5: Variant = 0
		while _i5 < _it4.size():
			var side: Variant = _it4[_i5]
			_i5 += 1
			side.autoChoose()
	self.commitChoices()
	return null

func commitChoices() -> Variant:
	if _dyn.has("commitChoices"):
		return JS.call_fn(_dyn["commitChoices"], self, [])
	self.updateSpeed()
	var oldQueue: Variant = self.queue.list
	self.queue.clear()
	if not (self.allChoicesDone()):
		JS.throw_error(JS.error("Not all choices done", "Error"))
		return null
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var choice: Variant = side.getChoice()
		if choice:
			self.inputLog.append((">" + side.id + " " + choice))
	var _it3: Variant = self.sides
	var _i4: Variant = 0
	while _i4 < _it3.size():
		var side_2: Variant = _it3[_i4]
		_i4 += 1
		side_2.commitChoices()
	self.clearRequest()
	self.queue.sort()
	JS.push(self.queue.list, JS.iter(oldQueue))
	self.requestState = ""
	var _it5: Variant = self.sides
	var _i6: Variant = 0
	while _i6 < _it5.size():
		var side_3: Variant = _it5[_i6]
		_i6 += 1
		side_3.activeRequest = JS.NULL
	self.turnLoop()
	if ((self.log.size() - self.sentLogPos) > 500):
		self.sendUpdates()
	return null

func undoChoice(sideid: Variant = null) -> Variant:
	if _dyn.has("undoChoice"):
		return JS.call_fn(_dyn["undoChoice"], self, [sideid])
	var side: Variant = self.getSide(sideid)
	if not (side.requestState):
		return null
	if JS.getp(side.choice, "cantUndo"):
		side.emitChoiceError("Can't undo: A trapping/disabling effect would cause undo to leak information")
		return null
	var updated: Variant = false
	if (side.requestState == "move"):
		var _it1: Variant = JS.getp(side.choice, "actions")
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var action: Variant = _it1[_i2]
			_i2 += 1
			var pokemon: Variant = JS.getp(action, "pokemon")
			if (((not (JS.getp(action, "choice") == "move"))) or (not (pokemon))):
				continue
			var _f3: Variant = func(req: Variant = null) -> Variant:
				return side.updateDisabledRequest(pokemon, req)
			if side.updateRequestForPokemon(pokemon, _f3):
				updated = true
	side.clearChoice()
	if updated:
		side.emitRequest(side.activeRequest, true)
	return null

func allChoicesDone() -> Variant:
	if _dyn.has("allChoicesDone"):
		return JS.call_fn(_dyn["allChoicesDone"], self, [])
	var totalActions: Variant = 0
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		if side.isChoiceDone():
			if not (self.supportCancel):
				JS.setp(side.choice, "cantUndo", true)
			totalActions = totalActions + 1
	return (totalActions >= self.sides.size())

func hint(hint: Variant = null, once: Variant = null, side: Variant = null) -> Variant:
	if _dyn.has("hint"):
		return JS.call_fn(_dyn["hint"], self, [hint, once, side])
	if self.hints.has(((side.id + "|" + hint) if side else hint)):
		return null
	if side:
		self.addSplit(side.id, ["-hint", hint])
	else:
		self.add("-hint", hint)
	if once:
		self.hints.add(((side.id + "|" + hint) if side else hint))
	return null

func addSplit(side: Variant = null, secret: Variant = null, shared: Variant = null) -> Variant:
	if _dyn.has("addSplit"):
		return JS.call_fn(_dyn["addSplit"], self, [side, secret, shared])
	self.log.append(("|split|" + side))
	self.callv("add", JS.iter(secret))
	if JS.truthy(shared):
		self.callv("add", JS.iter(shared))
	else:
		self.log.append("")
	return null

func add(...parts: Array) -> Variant:
	if _dyn.has("add"):
		return JS.call_fn(_dyn["add"], self, [] + parts)
	var _f1: Variant = func(part: Variant = null) -> Variant:
		return (JS.type_of(part) == "function")
	if not (JS.some(parts, _f1)):
		self.log.append(("|" + JS.join(parts, "|")))
		return null
	var side: Variant = JS.NULL
	var secret: Variant = []
	var shared: Variant = []
	var _it2: Variant = parts
	var _i3: Variant = 0
	while _i3 < _it2.size():
		var part_2: Variant = _it2[_i3]
		_i3 += 1
		if (JS.type_of(part_2) == "function"):
			var split: Variant = JS.invoke(part_2, [])
			if ((side) and ((not JS.seq(side, JS.getp(split, "side"))))):
				JS.throw_error(JS.error("Multiple sides passed to add", "Error"))
				return null
			side = JS.getp(split, "side")
			secret.append(JS.getp(split, "secret"))
			shared.append(JS.getp(split, "shared"))
		else:
			secret.append(part_2)
			shared.append(part_2)
	self.addSplit(side, secret, shared)
	return null

func addMove(...args: Array) -> Variant:
	if _dyn.has("addMove"):
		return JS.call_fn(_dyn["addMove"], self, [] + args)
	self.lastMoveLine = self.log.size()
	self.log.append(("|" + JS.join(args, "|")))
	return null

func attrLastMove(...args: Array) -> Variant:
	if _dyn.has("attrLastMove"):
		return JS.call_fn(_dyn["attrLastMove"], self, [] + args)
	if (JS.to_num(self.lastMoveLine) < 0):
		return null
	if JS.getp(self.log, self.lastMoveLine).begins_with("|-anim|"):
		if JS.includes(args, "[still]"):
			JS.splice(self.log, self.lastMoveLine, 1, [])
			self.lastMoveLine = -1
			return null
	elif JS.includes(args, "[still]"):
		var parts: Variant = JS.split(JS.getp(self.log, self.lastMoveLine), "|")
		JS.setp(parts, 4, "")
		JS.setp(self.log, self.lastMoveLine, JS.join(parts, "|"))
	JS.setp(self.log, self.lastMoveLine, JS.getp(self.log, self.lastMoveLine) + ("|" + JS.join(args, "|")))
	return null

func retargetLastMove(newTarget: Variant = null) -> Variant:
	if _dyn.has("retargetLastMove"):
		return JS.call_fn(_dyn["retargetLastMove"], self, [newTarget])
	if (JS.to_num(self.lastMoveLine) < 0):
		return null
	var parts: Variant = JS.split(JS.getp(self.log, self.lastMoveLine), "|")
	JS.setp(parts, 4, newTarget.toString())
	JS.setp(self.log, self.lastMoveLine, JS.join(parts, "|"))
	return null

func debug(...activity: Array) -> Variant:
	if _dyn.has("debug"):
		return JS.call_fn(_dyn["debug"], self, [] + activity)
	if self.debugMode:
		self.callv("add", ["debug"] + JS.iter(activity))
	return null

func getDebugLog() -> Variant:
	if _dyn.has("getDebugLog"):
		return JS.call_fn(_dyn["getDebugLog"], self, [])
	var channelMessages: Variant = PSBattleMod.extractChannelMessages(JS.join(self.log, "\n"), [-1])
	return JS.join(JS.getp(channelMessages, -1), "\n")

func debugError(activity: Variant = null) -> Variant:
	if _dyn.has("debugError"):
		return JS.call_fn(_dyn["debugError"], self, [activity])
	self.add("debug", activity)
	return null

func getTeam(options: Variant = null) -> Variant:
	if _dyn.has("getTeam"):
		return JS.call_fn(_dyn["getTeam"], self, [options])
	var team: Variant = JS.getp(options, "team")
	if (JS.type_of(team) == "string"):
		team = PSTeamsMod.Teams.unpack(team)
	if JS.truthy(team):
		return team
	if not (JS.getp(options, "seed")):
		JS.setp(options, "seed", PSPRNG.generateSeed())
	if not (JS.truthy(self.teamGenerator)):
		self.teamGenerator = PSTeamsMod.Teams.getGenerator(self.format, JS.getp(options, "seed"))
	else:
		JS.call_method(self.teamGenerator, "setSeed", [JS.getp(options, "seed")])
	team = JS.call_method(self.teamGenerator, "getTeam", [options])
	return team

func showOpenTeamSheets() -> Variant:
	if _dyn.has("showOpenTeamSheets"):
		return JS.call_fn(_dyn["showOpenTeamSheets"], self, [])
	if (not JS.seq(self.turn, 0)):
		return null
	var _it1: Variant = self.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var _f4: Variant = func(pokemon: Variant = null) -> Variant:
			var set_: Variant = pokemon.set_
			var newSet: Variant = {"name": "", "species": JS.getp(set_, "species"), "item": JS.getp(set_, "item"), "ability": JS.getp(set_, "ability"), "moves": JS.getp(set_, "moves"), "nature": (JS.getp(set_, "nature") if JS.getp(self.format, "mod").begins_with("champions") else ""), "gender": pokemon.gender, "evs": JS.NULL, "ivs": JS.NULL, "level": JS.getp(set_, "level")}
			if ((JS.seq(self.gen, 8)) and (not (JS.call_method(self.ruleTable, "has", ["dynamaxclause"])))):
				JS.setp(newSet, "gigantamax", JS.getp(set_, "gigantamax"))
			if ((JS.seq(self.gen, 9)) and (not (JS.call_method(self.ruleTable, "has", ["terastalclause"])))):
				JS.setp(newSet, "teraType", JS.getp(set_, "teraType"))
			var _f3: Variant = func(m: Variant = null) -> Variant:
				return JS.seq(JS.getp(self.dex.moves.get_(m), "id"), "hiddenpower")
			if JS.some(JS.getp(set_, "moves"), _f3):
				JS.setp(newSet, "hpType", JS.getp(set_, "hpType"))
			if ((((JS.seq(JS.invoke(PSDexMod.toID, [JS.getp(set_, "species")]), "zacian")) and (JS.seq(JS.invoke(PSDexMod.toID, [JS.getp(set_, "item")]), "rustedsword")))) or (((JS.seq(JS.invoke(PSDexMod.toID, [JS.getp(set_, "species")]), "zamazenta")) and (JS.seq(JS.invoke(PSDexMod.toID, [JS.getp(set_, "item")]), "rustedshield"))))):
				JS.setp(newSet, "species", JS.getp(PSDexMod.Dex.species.get_((JS.getp(set_, "species") + "crowned")), "name"))
				var crowned: Variant = {"Zacian-Crowned": "behemothblade", "Zamazenta-Crowned": "behemothbash"}
				var ironHeadIndex: Variant = JS.index_of(JS.map(JS.getp(set_, "moves"), PSDexMod.toID), "ironhead")
				if (ironHeadIndex >= 0):
					JS.setp(JS.getp(newSet, "moves"), ironHeadIndex, JS.getp(crowned, JS.getp(newSet, "species")))
			return newSet
		var team: Variant = JS.map(side.pokemon, _f4)
		self.add("showteam", side.id, PSTeamsMod.Teams.pack(team))
	return null

func setPlayer(slot: Variant = null, options: Variant = null) -> Variant:
	if _dyn.has("setPlayer"):
		return JS.call_fn(_dyn["setPlayer"], self, [slot, options])
	var side: Variant = null
	var didSomething: Variant = true
	var slotNum: Variant = (JS.parse_int(JS.getp(slot, 1)) - 1)
	if not (JS.getp(self.sides, slotNum)):
		var team: Variant = self.getTeam(options)
		side = PSSide.new((JS.getp(options, "name") if (JS.getp(options, "name")) else ("Player " + JS.string((slotNum + 1)))), self, slotNum, team)
		if JS.getp(options, "avatar"):
			side.avatar = (JS.getp(options, "avatar"))
		JS.setp(self.sides, slotNum, side)
	else:
		side = JS.getp(self.sides, slotNum)
		didSomething = false
		if ((JS.getp(options, "name")) and ((not JS.seq(side.name, JS.getp(options, "name"))))):
			side.name = JS.getp(options, "name")
			didSomething = true
		if ((JS.getp(options, "avatar")) and ((not JS.seq(side.avatar, (JS.getp(options, "avatar")))))):
			side.avatar = (JS.getp(options, "avatar"))
			didSomething = true
		if JS.truthy(JS.getp(options, "team")):
			JS.throw_error(JS.error(("Player " + slot + " already has a team!"), "Error"))
			return null
	if ((JS.truthy(JS.getp(options, "team"))) and ((not (JS.type_of(JS.getp(options, "team")) == "string")))):
		JS.setp(options, "team", PSTeamsMod.Teams.pack(JS.getp(options, "team")))
	if not (didSomething):
		return null
	self.inputLog.append(((">player " + slot + " ") + JS.json_stringify(options)))
	self.add("player", side.id, side.name, side.avatar, (JS.getp(options, "rating") if JS.truthy(JS.getp(options, "rating")) else ""))
	var _f1: Variant = func(playerSide: Variant = null) -> Variant:
		return (not not (playerSide))
	if ((JS.every(self.sides, _f1)) and (not (self.started))):
		self.start()
	return null

func join(slot: Variant = null, name_: Variant = null, avatar: Variant = null, team: Variant = null) -> Variant:
	if _dyn.has("join"):
		return JS.call_fn(_dyn["join"], self, [slot, name_, avatar, team])
	self.setPlayer(slot, {"name": name_, "avatar": avatar, "team": team})
	return self.getSide(slot)

func sendUpdates() -> Variant:
	if _dyn.has("sendUpdates"):
		return JS.call_fn(_dyn["sendUpdates"], self, [])
	if (JS.to_num(self.sentLogPos) >= self.log.size()):
		return null
	JS.call_fn(self.send, self, ["update", JS.arr_slice(self.log, self.sentLogPos)])
	if not (self.sentRequests):
		var _it1: Variant = self.sides
		var _i2: Variant = 0
		while _i2 < _it1.size():
			var side: Variant = _it1[_i2]
			_i2 += 1
			side.emitRequest()
		self.sentRequests = true
	self.sentLogPos = self.log.size()
	if ((not (self.sentEnd)) and (self.ended)):
		var log: Variant = {"winner": self.winner, "seed": self.prngSeed, "turns": self.turn, "p1": JS.getp(self.sides, 0).name, "p2": JS.getp(self.sides, 1).name, "p3": (null if JS.nullish(JS.getp(self.sides, 2)) else JS.getp(self.sides, 2).name), "p4": (null if JS.nullish(JS.getp(self.sides, 3)) else JS.getp(self.sides, 3).name), "p1team": JS.getp(self.sides, 0).team, "p2team": JS.getp(self.sides, 1).team, "p3team": (null if JS.nullish(JS.getp(self.sides, 2)) else JS.getp(self.sides, 2).team), "p4team": (null if JS.nullish(JS.getp(self.sides, 3)) else JS.getp(self.sides, 3).team), "score": [JS.getp(self.sides, 0).pokemonLeft, JS.getp(self.sides, 1).pokemonLeft], "inputLog": self.inputLog}
		if JS.getp(self.sides, 2):
			JS.getp(log, "score").append(JS.getp(self.sides, 2).pokemonLeft)
		else:
			JS.del(log, "p3")
			JS.del(log, "p3team")
		if JS.getp(self.sides, 3):
			JS.getp(log, "score").append(JS.getp(self.sides, 3).pokemonLeft)
		else:
			JS.del(log, "p4")
			JS.del(log, "p4team")
		JS.call_fn(self.send, self, ["end", JS.json_stringify(log)])
		self.sentEnd = true
	return null

func getSide(sideid: Variant = null) -> Variant:
	if _dyn.has("getSide"):
		return JS.call_fn(_dyn["getSide"], self, [sideid])
	return JS.getp(self.sides, (JS.parse_int(JS.getp(sideid, 1)) - 1))

func getOverflowedTurnCount() -> Variant:
	if _dyn.has("getOverflowedTurnCount"):
		return JS.call_fn(_dyn["getOverflowedTurnCount"], self, [])
	return (JS.call_fn(self.trunc, self, [(self.turn - 1), 8]) if (JS.to_num(self.gen) >= 8) else (self.turn - 1))

func initEffectState(obj: Variant = null, effectOrder: Variant = null) -> Variant:
	if _dyn.has("initEffectState"):
		return JS.call_fn(_dyn["initEffectState"], self, [obj, effectOrder])
	if not (JS.getp(obj, "id")):
		JS.setp(obj, "id", "")
	if (not (effectOrder == null)):
		JS.setp(obj, "effectOrder", effectOrder)
	elif ((((JS.getp(obj, "id")) and (JS.truthy(JS.getp(obj, "target"))))) and (((not ((JS.getp(obj, "target") is PSPokemon))) or (JS.getp(obj, "target").isActive)))):
		var _t1: Variant = self.effectOrder
		self.effectOrder = _t1 + 1
		JS.setp(obj, "effectOrder", _t1)
	else:
		JS.setp(obj, "effectOrder", 0)
	return obj

func clearEffectState(state: Variant = null) -> Variant:
	if _dyn.has("clearEffectState"):
		return JS.call_fn(_dyn["clearEffectState"], self, [state])
	JS.setp(state, "id", "")
	for _k1: Variant in JS.keys(state):
		var k: Variant = _k1
		if (((k == "id")) or ((k == "target"))):
			continue
		elif (k == "effectOrder"):
			JS.setp(state, "effectOrder", 0)
		else:
			JS.del(state, k)
	return null

func destroy() -> Variant:
	if _dyn.has("destroy"):
		return JS.call_fn(_dyn["destroy"], self, [])
	self.field.destroy()
	JS.setp((self), "field", JS.NULL)
	var i: Variant = 0
	while (i < self.sides.size()):
		if JS.getp(self.sides, i):
			JS.getp(self.sides, i).destroy()
			JS.setp(self.sides, i, JS.NULL)
		i = i + 1
	var _it1: Variant = self.queue.list
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var action: Variant = _it1[_i2]
		_i2 += 1
		JS.del((action), "pokemon")
	self.queue.battle = JS.NULL
	self.queue = JS.NULL
	JS.setp((self), "log", [])
	return null
