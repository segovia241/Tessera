class_name TBattleCutin
extends Control
## The trainer's presentation before a mechanic, a port of NoomEngine's `MegaCutin`: a band with
## the trainer's portrait slides in from the left while the message box shows what the trainer
## says, then leaves and frees itself. Move the band and change the portrait in the scene.

@export var band: Control
@export var portrait: TextureRect
@export var trainer_texture: Texture2D
## Shows only the upper half of the texture (to use a whole trainer sprite).
@export var upper_half: bool = false
@export var slide_time: float = 0.32
@export var hide_time: float = 0.25

var speed: float = 1.0


func _ready() -> void:
	set_trainer(trainer_texture)


func set_trainer(texture: Texture2D) -> void:
	trainer_texture = texture
	if portrait == null:
		return
	if texture != null and upper_half:
		var half: AtlasTexture = AtlasTexture.new()
		half.atlas = texture
		half.region = Rect2(0.0, 0.0, texture.get_width(), texture.get_height() / 2.0)
		portrait.texture = half
	else:
		portrait.texture = texture


func show_in() -> void:
	visible = true
	modulate.a = 1.0
	var rest: float = band.position.x
	band.position.x = rest - band.size.x
	var tween: Tween = create_tween()
	tween.set_speed_scale(speed)
	tween.tween_property(band, "position:x", rest, slide_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished


func hide_out() -> void:
	var tween: Tween = create_tween()
	tween.set_speed_scale(speed)
	tween.set_parallel(true)
	tween.tween_property(band, "position:x", band.position.x + 80.0, hide_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "modulate:a", 0.0, hide_time)
	await tween.finished
	visible = false
	queue_free()
