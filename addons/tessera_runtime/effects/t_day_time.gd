class_name TDayTime
extends RefCounted
## The hour of the day the map's light follows (`TesseraScreenEffects`): the device's clock, as
## Black 2 / White 2 read the console's, unless the setting `effects/hour` fixes one (the debug
## menu's Effects section: real time, or 6, 12, 18 and 22 o'clock to look at each light).

const HOUR: StringName = &"effects/hour"
## The setting's value for the device's clock.
const REAL: int = -1
## The hours the debug entry goes through after the real time.
const FIXED_HOURS: Array[int] = [6, 12, 18, 22]


## The hour now, 0.0 to 24.0 (14.5 is half past two in the afternoon).
static func hour() -> float:
	var fixed: int = int(TSettings.value(HOUR, REAL)) if TSettings.is_defined(HOUR) else REAL
	if fixed >= 0:
		return float(fixed)
	var now: Dictionary = Time.get_time_dict_from_system()
	return float(int(now.get("hour", 12))) + float(int(now.get("minute", 0))) / 60.0


## The debug entry's action: real time, then each of `FIXED_HOURS`, then real time again.
static func cycle() -> String:
	var current: int = int(TSettings.value(HOUR, REAL))
	var at: int = FIXED_HOURS.find(current)
	var following: int = FIXED_HOURS[0] if current < 0 else (FIXED_HOURS[at + 1] if at >= 0 and at + 1 < FIXED_HOURS.size() else REAL)
	TSettings.set_value(HOUR, following)
	return ""


## The debug entry's state: "Real" or the fixed hour.
static func status() -> String:
	var current: int = int(TSettings.value(HOUR, REAL))
	if current < 0:
		return str(TranslationServer.translate(&"EFFECTS_HOUR_REAL"))
	return "%d:00" % current
