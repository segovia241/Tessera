class_name PSField
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var battle: Variant = null
var id: Variant = null
var weather: Variant = null
var weatherState: Variant = null
var terrain: Variant = null
var terrainState: Variant = null
var pseudoWeather: Variant = null
const _CTOR_FIELDS_PSField: Dictionary = {"battle": true, "id": true, "pseudoWeather": true, "terrain": true, "terrainState": true, "weather": true, "weatherState": true}

func _init(battle: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.battle = battle
	var fieldScripts: Variant = (JS.getp(self.battle.format, "field") if JS.truthy(JS.getp(self.battle.format, "field")) else JS.getp(JS.getp(self.battle.dex.data, "Scripts"), "field"))
	if JS.truthy(fieldScripts):
		JS.assign(self, fieldScripts)
	self.id = ""
	self.weather = ""
	self.weatherState = self.battle.initEffectState({"id": ""})
	self.terrain = ""
	self.terrainState = self.battle.initEffectState({"id": ""})
	self.pseudoWeather = {}

func setWeather(status: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if _dyn.has("setWeather"):
		return JS.call_fn(_dyn["setWeather"], self, [status, source, sourceEffect])
	if source == null:
		source = JS.NULL
	if sourceEffect == null:
		sourceEffect = JS.NULL
	status = self.battle.dex.conditions.get_(status)
	if ((not (JS.truthy(sourceEffect))) and (JS.truthy(self.battle.effect))):
		sourceEffect = self.battle.effect
	if ((not (source)) and (JS.truthy((null if JS.nullish(self.battle.event) else JS.getp(self.battle.event, "target"))))):
		source = JS.getp(self.battle.event, "target")
	if JS.seq(source, "debug"):
		source = JS.getp(JS.getp(self.battle.sides, 0).active, 0)
	if JS.seq(self.weather, JS.getp(status, "id")):
		if JS.seq((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")), "Ability"):
			if (((JS.to_num(self.battle.gen) > 5)) or (JS.seq(JS.getp(self.weatherState, "duration"), 0))):
				return false
		elif (((JS.to_num(self.battle.gen) > 2)) or (JS.seq(JS.getp(status, "id"), "sandstorm"))):
			return false
	if source:
		var result: Variant = self.battle.runEvent("SetWeather", source, source, status)
		if not (JS.truthy(result)):
			if JS.seq(result, false):
				if (null if JS.nullish((sourceEffect)) else JS.getp((sourceEffect), "weather")):
					self.battle.add("-fail", source, sourceEffect, ("[from] " + JS.string(self.weather)))
				elif JS.seq((null if JS.nullish(sourceEffect) else JS.getp(sourceEffect, "effectType")), "Ability"):
					self.battle.add("-ability", source, sourceEffect, ("[from] " + JS.string(self.weather)), "[fail]")
			return JS.NULL
	var prevWeather: Variant = self.weather
	var prevWeatherState: Variant = self.weatherState
	self.weather = JS.getp(status, "id")
	self.weatherState = self.battle.initEffectState({"id": JS.getp(status, "id")})
	if source:
		JS.setp(self.weatherState, "source", source)
		JS.setp(self.weatherState, "sourceSlot", source.getSlot())
	if JS.truthy(JS.getp(status, "duration")):
		JS.setp(self.weatherState, "duration", JS.getp(status, "duration"))
	if JS.truthy(JS.getp(status, "durationCallback")):
		if not (source):
			JS.throw_error(JS.error("setting weather without a source", "Error"))
			return null
		JS.setp(self.weatherState, "duration", JS.call_fn(JS.getp(status, "durationCallback"), self.battle, [source, source, sourceEffect]))
	if not (JS.truthy(self.battle.singleEvent("FieldStart", status, self.weatherState, self, source, sourceEffect))):
		self.weather = prevWeather
		self.weatherState = prevWeatherState
		return false
	self.battle.eachEvent("WeatherChange", sourceEffect)
	return true

func clearWeather() -> Variant:
	if _dyn.has("clearWeather"):
		return JS.call_fn(_dyn["clearWeather"], self, [])
	if not (JS.truthy(self.weather)):
		return false
	var prevWeather: Variant = self.getWeather()
	self.battle.singleEvent("FieldEnd", prevWeather, self.weatherState, self)
	self.weather = ""
	self.battle.clearEffectState(self.weatherState)
	self.battle.eachEvent("WeatherChange")
	return true

func effectiveWeather() -> Variant:
	if _dyn.has("effectiveWeather"):
		return JS.call_fn(_dyn["effectiveWeather"], self, [])
	if self.suppressingWeather():
		return ""
	return self.weather

func suppressingWeather() -> Variant:
	if _dyn.has("suppressingWeather"):
		return JS.call_fn(_dyn["suppressingWeather"], self, [])
	var _it1: Variant = self.battle.sides
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var side: Variant = _it1[_i2]
		_i2 += 1
		var _it3: Variant = side.active
		var _i4: Variant = 0
		while _i4 < _it3.size():
			var pokemon: Variant = _it3[_i4]
			_i4 += 1
			if ((((((((pokemon) and (not (pokemon.fainted)))) and (not (pokemon.ignoringAbility())))) and (JS.getp(pokemon.getAbility(), "suppressWeather")))) and (not (JS.truthy(JS.getp(pokemon.abilityState, "ending"))))):
				return true
	return false

func isWeather(weather: Variant = null) -> Variant:
	if _dyn.has("isWeather"):
		return JS.call_fn(_dyn["isWeather"], self, [weather])
	var ourWeather: Variant = self.effectiveWeather()
	if not ((weather is Array)):
		return JS.seq(ourWeather, JS.invoke(PSDexMod.toID, [weather]))
	return JS.includes(JS.map(weather, PSDexMod.toID), ourWeather)

func getWeather() -> Variant:
	if _dyn.has("getWeather"):
		return JS.call_fn(_dyn["getWeather"], self, [])
	return self.battle.dex.conditions.getByID(self.weather)

func setTerrain(status: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if _dyn.has("setTerrain"):
		return JS.call_fn(_dyn["setTerrain"], self, [status, source, sourceEffect])
	if source == null:
		source = JS.NULL
	if sourceEffect == null:
		sourceEffect = JS.NULL
	status = self.battle.dex.conditions.get_(status)
	if ((not (JS.truthy(sourceEffect))) and (JS.truthy(self.battle.effect))):
		sourceEffect = self.battle.effect
	if ((not (source)) and (JS.truthy((null if JS.nullish(self.battle.event) else JS.getp(self.battle.event, "target"))))):
		source = JS.getp(self.battle.event, "target")
	if JS.seq(source, "debug"):
		source = JS.getp(JS.getp(self.battle.sides, 0).active, 0)
	if not (source):
		JS.throw_error(JS.error("setting terrain without a source", "Error"))
		return null
	if JS.seq(self.terrain, JS.getp(status, "id")):
		return false
	var prevTerrain: Variant = self.terrain
	var prevTerrainState: Variant = self.terrainState
	self.terrain = JS.getp(status, "id")
	self.terrainState = self.battle.initEffectState({"id": JS.getp(status, "id"), "source": source, "sourceSlot": source.getSlot(), "duration": JS.getp(status, "duration")})
	if JS.truthy(JS.getp(status, "durationCallback")):
		JS.setp(self.terrainState, "duration", JS.call_fn(JS.getp(status, "durationCallback"), self.battle, [source, source, sourceEffect]))
	if not (JS.truthy(self.battle.singleEvent("FieldStart", status, self.terrainState, self, source, sourceEffect))):
		self.terrain = prevTerrain
		self.terrainState = prevTerrainState
		return false
	self.battle.eachEvent("TerrainChange", sourceEffect)
	return true

func clearTerrain() -> Variant:
	if _dyn.has("clearTerrain"):
		return JS.call_fn(_dyn["clearTerrain"], self, [])
	if not (JS.truthy(self.terrain)):
		return false
	var prevTerrain: Variant = self.getTerrain()
	self.battle.singleEvent("FieldEnd", prevTerrain, self.terrainState, self)
	self.terrain = ""
	self.battle.clearEffectState(self.terrainState)
	self.battle.eachEvent("TerrainChange")
	return true

func effectiveTerrain(target: Variant = null) -> Variant:
	if _dyn.has("effectiveTerrain"):
		return JS.call_fn(_dyn["effectiveTerrain"], self, [target])
	if ((JS.truthy(self.battle.event)) and (not (target))):
		target = JS.getp(self.battle.event, "target")
	return (self.terrain if JS.truthy(self.battle.runEvent("TryTerrain", target)) else "")

func isTerrain(terrain: Variant = null, target: Variant = null) -> Variant:
	if _dyn.has("isTerrain"):
		return JS.call_fn(_dyn["isTerrain"], self, [terrain, target])
	var ourTerrain: Variant = self.effectiveTerrain(target)
	if not ((terrain is Array)):
		return JS.seq(ourTerrain, JS.invoke(PSDexMod.toID, [terrain]))
	return JS.includes(JS.map(terrain, PSDexMod.toID), ourTerrain)

func getTerrain() -> Variant:
	if _dyn.has("getTerrain"):
		return JS.call_fn(_dyn["getTerrain"], self, [])
	return self.battle.dex.conditions.getByID(self.terrain)

func addPseudoWeather(status: Variant = null, source: Variant = null, sourceEffect: Variant = null) -> Variant:
	if _dyn.has("addPseudoWeather"):
		return JS.call_fn(_dyn["addPseudoWeather"], self, [status, source, sourceEffect])
	if source == null:
		source = JS.NULL
	if sourceEffect == null:
		sourceEffect = JS.NULL
	if ((not (source)) and (JS.truthy((null if JS.nullish(self.battle.event) else JS.getp(self.battle.event, "target"))))):
		source = JS.getp(self.battle.event, "target")
	if JS.seq(source, "debug"):
		source = JS.getp(JS.getp(self.battle.sides, 0).active, 0)
	status = self.battle.dex.conditions.get_(status)
	var state: Variant = JS.getp(self.pseudoWeather, JS.getp(status, "id"))
	if JS.truthy(state):
		if not (JS.truthy(JS.getp((status), "onFieldRestart"))):
			return false
		return self.battle.singleEvent("FieldRestart", status, state, self, source, sourceEffect)
	JS.setp(self.pseudoWeather, JS.getp(status, "id"), self.battle.initEffectState({"id": JS.getp(status, "id"), "source": source, "sourceSlot": (null if JS.nullish(source) else source.getSlot()), "duration": JS.getp(status, "duration")}))
	state = JS.getp(self.pseudoWeather, JS.getp(status, "id"))
	if JS.truthy(JS.getp(status, "durationCallback")):
		if not (source):
			JS.throw_error(JS.error("setting fieldcond without a source", "Error"))
			return null
		JS.setp(state, "duration", JS.call_fn(JS.getp(status, "durationCallback"), self.battle, [source, source, sourceEffect]))
	if not (JS.truthy(self.battle.singleEvent("FieldStart", status, state, self, source, sourceEffect))):
		JS.del(self.pseudoWeather, JS.getp(status, "id"))
		return false
	self.battle.runEvent("PseudoWeatherChange", source, source, status)
	return true

func getPseudoWeather(status: Variant = null) -> Variant:
	if _dyn.has("getPseudoWeather"):
		return JS.call_fn(_dyn["getPseudoWeather"], self, [status])
	status = self.battle.dex.conditions.get_(status)
	return (status if JS.truthy(JS.getp(self.pseudoWeather, JS.getp(status, "id"))) else JS.NULL)

func removePseudoWeather(status: Variant = null) -> Variant:
	if _dyn.has("removePseudoWeather"):
		return JS.call_fn(_dyn["removePseudoWeather"], self, [status])
	status = self.battle.dex.conditions.get_(status)
	var state: Variant = JS.getp(self.pseudoWeather, JS.getp(status, "id"))
	if not (JS.truthy(state)):
		return false
	self.battle.singleEvent("FieldEnd", status, state, self)
	JS.del(self.pseudoWeather, JS.getp(status, "id"))
	return true

func destroy() -> Variant:
	if _dyn.has("destroy"):
		return JS.call_fn(_dyn["destroy"], self, [])
	JS.setp((self), "battle", JS.NULL)
	return null
