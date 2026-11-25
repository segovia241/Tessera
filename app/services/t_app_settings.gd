class_name TAppSettings
extends RefCounted
## App preferences stored in user://settings.cfg: theme mode (system, light or dark) and UI scale.

const DEFAULT_PATH: String = "user://settings.cfg"
const MODE_SYSTEM: StringName = &"system"
const MODE_LIGHT: StringName = &"light"
const MODE_DARK: StringName = &"dark"
const MODES: Array[StringName] = [MODE_SYSTEM, MODE_LIGHT, MODE_DARK]
const SCALES: Array[float] = [0.85, 1.0, 1.15, 1.3]
const SCALE_NAMES: Array[String] = ["APP_SETTINGS_SCALE_SMALL", "APP_SETTINGS_SCALE_DEFAULT", "APP_SETTINGS_SCALE_LARGE", "APP_SETTINGS_SCALE_LARGER"]

var path: String = DEFAULT_PATH
var theme_mode: StringName = MODE_SYSTEM
var ui_scale: float = 1.0


func _init(p_path: String = DEFAULT_PATH) -> void:
	path = p_path
	load_settings()


func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(path) != OK:
		return
	var mode: StringName = StringName(str(cfg.get_value("ui", "theme_mode", MODE_SYSTEM)))
	theme_mode = mode if mode in MODES else MODE_SYSTEM
	ui_scale = clampf(float(cfg.get_value("ui", "scale", 1.0)), 0.5, 2.0)


func save() -> Error:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("ui", "theme_mode", String(theme_mode))
	cfg.set_value("ui", "scale", ui_scale)
	return cfg.save(path)


func is_dark() -> bool:
	if theme_mode == MODE_SYSTEM:
		return DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode()
	return theme_mode == MODE_DARK


func scale_index() -> int:
	var best: int = 1
	for i: int in SCALES.size():
		if absf(SCALES[i] - ui_scale) < absf(SCALES[best] - ui_scale):
			best = i
	return best
