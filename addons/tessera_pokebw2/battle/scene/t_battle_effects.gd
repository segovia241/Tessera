class_name TBattleEffects
extends Node
## Placeholder animations of the battle: switch in and out, faint, move use, hits, stat changes,
## form changes and the mechanics (Mega Evolution, Z-Power, Dynamax, Terastallization). Each method
## is a hook point: extend this class and override any of them with real animations (the presenter
## awaits them, so the timeline waits for whatever they play), or connect to `effect_started`.

signal effect_started(effect: StringName, slot: TBattleSlot)

@export var switch_time: float = 0.35
@export var faint_time: float = 0.5
@export var hit_time: float = 0.3
@export var pulse_time: float = 0.6
@export var dynamax_scale: float = 1.5
@export var dynamax_tint: Color = Color(1.5, 0.75, 0.85)
@export var stat_up_tint: Color = Color(0.6, 0.8, 1.6)
@export var stat_down_tint: Color = Color(1.6, 0.7, 0.6)
@export var mega_tint: Color = Color(2.2, 2.0, 2.4)
@export var z_tint: Color = Color(2.2, 1.9, 0.9)

var speed: float = 1.0


func switch_in(slot: TBattleSlot) -> void:
	effect_started.emit(&"switch_in", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		return
	slot.reset_sprite()
	var rest: Vector2 = sprite.scale
	var tint: Color = sprite.modulate
	sprite.scale = rest * 0.1
	sprite.modulate = Color(tint.r, tint.g, tint.b, 0.0)
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", rest, switch_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate", tint, switch_time * 0.6)
	await _play(tween)


func switch_out(slot: TBattleSlot) -> void:
	effect_started.emit(&"switch_out", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", sprite.scale * 0.1, switch_time)
	tween.tween_property(sprite, "modulate:a", 0.0, switch_time)
	await _play(tween)
	sprite.visible = false


func faint(slot: TBattleSlot) -> void:
	effect_started.emit(&"faint", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "position:y", sprite.position.y + 40.0, faint_time).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "modulate:a", 0.0, faint_time)
	await _play(tween)
	sprite.visible = false


func move_used(slot: TBattleSlot, _move_id: String) -> void:
	effect_started.emit(&"move", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var lunge: Vector2 = Vector2(12.0, -6.0) if slot.near else Vector2(-12.0, 6.0)
	var tween: Tween = _tween()
	tween.tween_property(sprite, "position", slot.rest_position + lunge, 0.1)
	tween.tween_property(sprite, "position", slot.rest_position, 0.12)
	await _play(tween)


func hit(slot: TBattleSlot) -> void:
	effect_started.emit(&"hit", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	var step: float = hit_time / 6.0
	for i: int in 3:
		tween.tween_property(sprite, "modulate:a", 0.2, step)
		tween.tween_property(sprite, "modulate:a", slot.body_tint.a, step)
	await _play(tween)


func stat_change(slot: TBattleSlot, up: bool) -> void:
	effect_started.emit(&"stat_up" if up else &"stat_down", slot)
	await _flash(slot, stat_up_tint if up else stat_down_tint)


func form_change(slot: TBattleSlot, texture: Texture2D, tint: Color) -> void:
	effect_started.emit(&"form_change", slot)
	var sprite: Sprite2D = slot.sprite
	if sprite == null:
		slot.set_texture(texture, tint)
		return
	var tween: Tween = _tween()
	tween.tween_property(sprite, "modulate", Color(3.0, 3.0, 3.0, 1.0), pulse_time * 0.5)
	await _play(tween)
	slot.set_texture(texture, tint)
	var back: Tween = _tween()
	back.tween_property(sprite, "modulate", slot.body_tint, pulse_time * 0.5)
	await _play(back)


func mega(slot: TBattleSlot) -> void:
	effect_started.emit(&"mega", slot)
	await _pulse(slot, mega_tint)


func primal(slot: TBattleSlot) -> void:
	effect_started.emit(&"primal", slot)
	await _pulse(slot, mega_tint)


func ultra_burst(slot: TBattleSlot) -> void:
	effect_started.emit(&"ultra_burst", slot)
	await _pulse(slot, z_tint)


func z_power(slot: TBattleSlot) -> void:
	effect_started.emit(&"z_power", slot)
	await _pulse(slot, z_tint)


func terastallize(slot: TBattleSlot, color: Color) -> void:
	effect_started.emit(&"terastallize", slot)
	await _pulse(slot, Color(color.r * 2.0, color.g * 2.0, color.b * 2.0, 1.0))


func dynamax(slot: TBattleSlot, on: bool) -> void:
	effect_started.emit(&"dynamax" if on else &"dynamax_end", slot)
	slot.size_factor = dynamax_scale if on else 1.0
	slot.body_tint = dynamax_tint if on else Color.WHITE
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "scale", slot.rest_scale * slot.size_factor, pulse_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate", slot.body_tint, pulse_time)
	await _play(tween)


func weather(_weather_id: String, _upkeep: bool) -> void:
	effect_started.emit(&"weather", null)


func field(_effect_id: String, _started: bool) -> void:
	effect_started.emit(&"field", null)


func _pulse(slot: TBattleSlot, tint: Color) -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var rest: Vector2 = slot.rest_scale * slot.size_factor
	var tween: Tween = _tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "modulate", tint, pulse_time * 0.5)
	tween.tween_property(sprite, "scale", rest * 1.15, pulse_time * 0.5)
	tween.chain().tween_property(sprite, "modulate", slot.body_tint, pulse_time * 0.5)
	tween.tween_property(sprite, "scale", rest, pulse_time * 0.5)
	await _play(tween)


func _flash(slot: TBattleSlot, tint: Color) -> void:
	var sprite: Sprite2D = slot.sprite
	if sprite == null or not sprite.visible:
		return
	var tween: Tween = _tween()
	tween.tween_property(sprite, "modulate", tint, pulse_time * 0.3)
	tween.tween_property(sprite, "modulate", slot.body_tint, pulse_time * 0.3)
	await _play(tween)


func _tween() -> Tween:
	var tween: Tween = create_tween()
	if speed > 0.0:
		tween.set_speed_scale(speed)
	return tween


func _play(tween: Tween) -> void:
	if speed <= 0.0:
		tween.custom_step(3600.0)
		return
	await tween.finished
