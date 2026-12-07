@warning_ignore_start("integer_division")
class_name TKuroniaCGearClock
extends Control
## The C-Gear's clock (c_gear_sw.c, CGearSw_UpdateClock): a plate for AM and one for PM, whose colon
## shows on even seconds and hides on odd ones (`*_blink`), and four digits, each a `TextureRect`
## with an `AtlasTexture` of `clock_digits.png` whose region the clock moves to the digit.
## CGearSw_UpdateClock writes the hour as it comes from the clock (0 to 23); the owner's pictures of
## the C-Gear show the hour from 1 to 12 with AM or PM, which `twelve_hour` does.

@export var digits: Array[TextureRect] = []
@export var am_plate: CanvasItem
@export var am_blink: CanvasItem
@export var pm_plate: CanvasItem
@export var pm_blink: CanvasItem
@export var twelve_hour: bool = true

var _shown: String = ""


func _ready() -> void:
	_update()


func _process(_delta: float) -> void:
	_update()


func _update() -> void:
	var now: Dictionary = Time.get_time_dict_from_system()
	var hour: int = int(now.get("hour", 0))
	var minute: int = int(now.get("minute", 0))
	var colon: bool = int(now.get("second", 0)) % 2 == 0
	var pm: bool = hour >= 12
	var shown_hour: int = hour
	if twelve_hour:
		shown_hour = hour % 12
		if shown_hour == 0:
			shown_hour = 12
	var key: String = "%02d%02d%s%s" % [shown_hour, minute, pm, colon]
	if key == _shown:
		return
	_shown = key
	_show(am_plate, not pm and colon)
	_show(am_blink, not pm and not colon)
	_show(pm_plate, pm and colon)
	_show(pm_blink, pm and not colon)
	var values: Array[int] = [shown_hour / 10, shown_hour % 10, minute / 10, minute % 10]
	for i: int in mini(digits.size(), values.size()):
		var rect: TextureRect = digits[i]
		var atlas: AtlasTexture = rect.texture as AtlasTexture if rect != null else null
		if atlas != null:
			atlas.region.position.x = values[i] * atlas.region.size.x


func _show(item: CanvasItem, on: bool) -> void:
	if item != null:
		item.visible = on
