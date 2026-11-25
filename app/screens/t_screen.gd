class_name TScreen
extends Control
## Base of the full-window screens of the app. [TesseraApp] keeps them in a stack; override
## [method handle_back] to intercept the back action.

var app: TesseraApp


func _init(p_app: TesseraApp = null) -> void:
	app = p_app
	set_anchors_preset(Control.PRESET_FULL_RECT)


func handle_back() -> bool:
	return false


func on_shown() -> void:
	pass


func retranslate() -> void:
	pass


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		retranslate()


func is_phone() -> bool:
	return size.x < TTokens.PHONE_MAX_WIDTH
