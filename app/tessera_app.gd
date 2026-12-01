class_name TesseraApp
extends Control
## Root of the Tessera application: owns the services, applies theme and UI scale, keeps the screen
## stack and the overlay layer used by dialogs and toasts.

signal theme_applied(dark: bool)
signal screen_changed(screen: TScreen)

var registry_path: String = TProjectService.DEFAULT_REGISTRY
var settings_path: String = TAppSettings.DEFAULT_PATH
var locale_path: String = TLocale.DEFAULT_PATH
var modules_dir: String = TModuleRegistry.DEFAULT_DIR
var projects_dir: String = ""
var exports_dir: String = ""
var manage_window: bool = true

var service: TProjectService
var settings: TAppSettings
var modules: TModuleRegistry
var screens: Control
var overlay: Control
var is_dark: bool = false
var _stack: Array[TScreen] = []


## F11 switches the app's window between windowed and fullscreen (it always opens windowed).
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


## Switches the window between windowed and fullscreen (desktop only).
static func toggle_fullscreen() -> void:
	if DisplayServer.get_name() == "headless" or not TSettings.has_window():
		return
	var full: bool = DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	TSettings.controls_window = false
	if DisplayServer.get_name() != "headless" and TSettings.has_window():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(&"Master"), TSettings.DEFAULT_MASTER_VOLUME)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	TLocale.user_path = locale_path
	TLocale.load_user()
	if service == null:
		service = TProjectService.new(registry_path)
	if settings == null:
		settings = TAppSettings.new(settings_path)
	if modules == null:
		modules = TModuleRegistry.new(modules_dir)
	if projects_dir.is_empty():
		projects_dir = TProjectService.default_projects_dir()
	var background: PanelContainer = PanelContainer.new()
	background.theme_type_variation = TTokens.BACKGROUND
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	screens = Control.new()
	screens.set_anchors_preset(Control.PRESET_FULL_RECT)
	screens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screens)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_to_group(TUi.OVERLAY_GROUP)
	add_child(overlay)
	apply_settings()
	if manage_window:
		get_window().size_changed.connect(_apply_scale)
	push_screen(TProjectManagerScreen.new(self))


func apply_settings() -> void:
	is_dark = settings.is_dark()
	theme = TUi.load_theme(is_dark)
	_apply_scale()
	theme_applied.emit(is_dark)


func _apply_scale() -> void:
	if manage_window:
		TUi.apply_window_scale(get_window(), settings.ui_scale)


func set_theme_mode(mode: StringName) -> void:
	settings.theme_mode = mode
	settings.save()
	apply_settings()


func set_locale(code: String) -> void:
	TLocale.set_locale(code)


func set_ui_scale(value: float) -> void:
	settings.ui_scale = value
	settings.save()
	apply_settings()


func current_screen() -> TScreen:
	return _stack[_stack.size() - 1] if not _stack.is_empty() else null


func push_screen(screen: TScreen) -> void:
	var top: TScreen = current_screen()
	if top != null:
		top.visible = false
	_stack.append(screen)
	screens.add_child(screen)
	screen.on_shown()
	screen_changed.emit(screen)


func pop_screen() -> void:
	if _stack.size() <= 1:
		return
	var top: TScreen = _stack.pop_back()
	top.queue_free()
	var below: TScreen = current_screen()
	below.visible = true
	below.on_shown()
	screen_changed.emit(below)


func open_project(path: String) -> void:
	if not TProjectService.is_project_dir(path):
		TToast.show_message(self, tr("APP_PROJECT_MISSING"), TToast.KIND_ERROR)
		return
	var info: Dictionary = service.register(path)
	push_screen(TEditorScreen.new(self, info))


func open_settings() -> void:
	push_screen(TSettingsScreen.new(self))


func open_dialogs() -> Array[TDialog]:
	var result: Array[TDialog] = []
	for child: Node in overlay.get_children():
		var d: TDialog = child as TDialog
		if d != null and d.is_open:
			result.append(d)
	return result


func go_back() -> bool:
	var dialogs: Array[TDialog] = open_dialogs()
	if not dialogs.is_empty():
		var top: TDialog = dialogs[dialogs.size() - 1]
		if top.dismissable:
			top.close()
		return true
	var screen: TScreen = current_screen()
	if screen != null and screen.handle_back():
		return true
	if _stack.size() > 1:
		pop_screen()
		return true
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not go_back():
			get_tree().quit()
