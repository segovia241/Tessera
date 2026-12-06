class_name TWeather
extends RefCounted
## The weather over the map being played, drawn in code over it (`TWeatherView`): the values of
## `TMapProperties.Weather`. A map starts with its properties' weather; scripts change it as
## pokeemerald's do: `setweather WEATHER_X` keeps it for later, `doweather` shows it (fading over the
## map's `weather_fade_time`), `resetweather` keeps the map's own again. A script's weather lasts
## until the player goes to another map. The constants are Tessera's names (`WEATHER_RAIN`,
## `WEATHER_HARSH_SUN`…) and pokeemerald's (`WEATHER_SUNNY_CLOUDS`, `WEATHER_RAIN_THUNDERSTORM`…).

const LAYER_NAME: String = "Weather"
const NAMES: Dictionary[String, int] = {
	"WEATHER_NONE": TMapProperties.Weather.NONE, "WEATHER_CLEAR": TMapProperties.Weather.CLEAR,
	"WEATHER_CLOUDY": TMapProperties.Weather.CLOUDY, "WEATHER_OVERCAST": TMapProperties.Weather.OVERCAST,
	"WEATHER_RAIN": TMapProperties.Weather.RAIN, "WEATHER_DOWNPOUR": TMapProperties.Weather.DOWNPOUR,
	"WEATHER_THUNDERSTORM": TMapProperties.Weather.THUNDERSTORM, "WEATHER_SNOW": TMapProperties.Weather.SNOW,
	"WEATHER_BLIZZARD": TMapProperties.Weather.BLIZZARD, "WEATHER_FOG": TMapProperties.Weather.FOG,
	"WEATHER_SANDSTORM": TMapProperties.Weather.SANDSTORM, "WEATHER_ASH": TMapProperties.Weather.ASH,
	"WEATHER_HARSH_SUN": TMapProperties.Weather.HARSH_SUN, "WEATHER_UNDERWATER_BUBBLES": TMapProperties.Weather.UNDERWATER_BUBBLES,
	"WEATHER_SUNNY_CLOUDS": TMapProperties.Weather.CLOUDY, "WEATHER_SUNNY": TMapProperties.Weather.CLEAR,
	"WEATHER_RAIN_THUNDERSTORM": TMapProperties.Weather.THUNDERSTORM, "WEATHER_FOG_HORIZONTAL": TMapProperties.Weather.FOG,
	"WEATHER_FOG_DIAGONAL": TMapProperties.Weather.FOG, "WEATHER_VOLCANIC_ASH": TMapProperties.Weather.ASH,
	"WEATHER_UNDERWATER": TMapProperties.Weather.UNDERWATER_BUBBLES, "WEATHER_SHADE": TMapProperties.Weather.OVERCAST,
	"WEATHER_DROUGHT": TMapProperties.Weather.HARSH_SUN,
}

## The weathers the debug entry goes through, in order, before going back to the map's own.
const DEBUG_CYCLE: Array[int] = [
	TMapProperties.Weather.RAIN, TMapProperties.Weather.DOWNPOUR, TMapProperties.Weather.THUNDERSTORM,
	TMapProperties.Weather.FOG, TMapProperties.Weather.SNOW, TMapProperties.Weather.BLIZZARD,
	TMapProperties.Weather.SANDSTORM, TMapProperties.Weather.ASH, TMapProperties.Weather.HARSH_SUN,
	TMapProperties.Weather.CLOUDY, TMapProperties.Weather.OVERCAST,
]
## Where the debug entry sits: the Effects section, after the hour (`TScreenEffects`).
const DEBUG_ORDER: int = 90

## The weather a script keeps for `doweather` (-1: the map's own).
static var saved: int = -1


static func register() -> void:
	for constant_name: String in NAMES:
		TScript.register_constant(constant_name, NAMES[constant_name])
	TScript.register("setweather", _set_command)
	TScript.register("doweather", _do_command)
	TScript.register("resetweather", _reset_command)
	var events: TMapTravel.Events = TMapTravel.events()
	if not events.map_entered.is_connected(on_map_entered):
		events.map_entered.connect(on_map_entered)
	var entry: TDebugMenu.Entry = TDebugMenu.register(&"weather", "DEBUG_WEATHER", "DEBUG_SECTION_EFFECTS", debug_cycle, DEBUG_ORDER)
	entry.status = debug_status


static func on_map_entered(map: TesseraMap, _entry: int) -> void:
	saved = -1
	show_on(map, map_weather(map), true)


## The weather `map` is showing or fading to (NONE when nothing is drawn).
static func heading(map: TesseraMap) -> int:
	var view: TWeatherView = view_of(map)
	return view.target() if view != null else TMapProperties.Weather.NONE


## The weather `map`'s properties set (NONE without properties).
static func map_weather(map: TesseraMap) -> int:
	return int(map.properties.weather) if map != null and map.properties != null else TMapProperties.Weather.NONE


static func fade_time(map: TesseraMap) -> float:
	return map.properties.weather_fade_time if map != null and map.properties != null else 1.0


## The weather drawn over `map` now (NONE when nothing is drawn).
static func current(map: TesseraMap) -> int:
	var view: TWeatherView = view_of(map)
	return view.weather if view != null else TMapProperties.Weather.NONE


static func view_of(map: TesseraMap) -> TWeatherView:
	return map.get_node_or_null(LAYER_NAME) as TWeatherView if map != null else null


## Shows `weather` over `map` (at once, or fading over the map's fade time).
static func show_on(map: TesseraMap, weather: int, at_once: bool = false) -> void:
	if map == null:
		return
	var view: TWeatherView = view_of(map)
	if view == null:
		if weather == TMapProperties.Weather.NONE or weather == TMapProperties.Weather.CLEAR:
			return
		view = TWeatherView.new()
		view.name = LAYER_NAME
		map.add_child(view, false, Node.INTERNAL_MODE_BACK)
	view.change_to(weather, 0.0 if at_once else fade_time(map))


## The debug entry's action: the weather of the map being played goes to the next one of
## `DEBUG_CYCLE` (fading, as a script's), and after the last back to the map's own. Until the
## player goes to another map.
static func debug_cycle() -> String:
	var map: TesseraMap = TDebugBuiltin.current_map()
	if map == null:
		return ""
	var at: int = DEBUG_CYCLE.find(heading(map))
	var following: int = DEBUG_CYCLE[0] if at < 0 else (DEBUG_CYCLE[at + 1] if at + 1 < DEBUG_CYCLE.size() else map_weather(map))
	show_on(map, following)
	return ""


## The debug entry's state: the name of the weather drawn now or coming (its `TMapProperties.Weather`
## key, not translated: a debug name).
static func debug_status() -> String:
	var map: TesseraMap = TDebugBuiltin.current_map()
	if map == null:
		return ""
	return str(TMapProperties.Weather.find_key(heading(map))).to_lower()


static func _map(ctx: TScriptContext) -> TesseraMap:
	return ctx.map if ctx != null else null


static func _set_command(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	saved = TScript.value(TScriptCommands.arg(a, 0, "0"))
	return null


static func _do_command(ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	var map: TesseraMap = _map(ctx)
	show_on(map, saved if saved >= 0 else map_weather(map))
	return null


static func _reset_command(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	saved = -1
	return null
