class_name TGenderSelectOption
extends Control
## How one choice of the gender selection screen is shown. The look of each state is a point of
## one animation, the timeline: the screen asks for a pose and the option moves along the
## timeline, forwards or backwards, until it reaches that pose's time. Without an animation
## player the option only shows `selected_frame`, dims and hides.

signal pressed

enum Pose { IDLE, FRONT, BACK, CHOSEN, DISMISSED }

## Shows the picture of the choice.
@export var picture_rect: TextureRect
## Shows the dim picture of the choice (the design decides when each one is seen).
@export var dim_picture_rect: TextureRect
## Shows the name of the choice.
@export var title_label: Label
## The area that is clicked or tapped to bring the choice to the front, and again to choose it.
@export var button: BaseButton
## Shown while the choice is in front or chosen.
@export var selected_frame: CanvasItem
## Plays `open_animation` when the screen opens and holds `timeline`.
@export var animation_player: AnimationPlayer
## The animation played once when the screen opens. It should end as the timeline is at
## `idle_time`.
@export var open_animation: StringName = &"open"
## The animation whose points are the poses below.
@export var timeline: StringName = &"choose"
## Seconds of the timeline where every choice is shown alike, before any is in front.
@export var idle_time: float = 0.0
## Seconds of the timeline where this choice is in front.
@export var front_time: float = 0.0
## Seconds of the timeline where another choice is in front.
@export var back_time: float = 0.0
## Seconds of the timeline where this choice has been made.
@export var chosen_time: float = 0.0
## Seconds of the timeline where another choice has been made.
@export var dismissed_time: float = 0.0
## How fast the timeline is travelled; 1 is its own speed.
@export var speed: float = 1.0
## The colour the option is multiplied by while another is in front, when it has no timeline.
@export var back_modulate: Color = Color(0.55, 0.55, 0.55, 1.0)

var option: TGenderOption = null
var pose: Pose = Pose.IDLE

var _time: float = 0.0
var _target: float = 0.0
var _opening: bool = false


func _ready() -> void:
	if button != null:
		button.pressed.connect(_on_button_pressed)


func setup(shown: TGenderOption) -> void:
	option = shown
	if picture_rect != null:
		picture_rect.texture = shown.picture
	if dim_picture_rect != null:
		dim_picture_rect.texture = shown.picture_dim if shown.picture_dim != null else shown.picture
	if title_label != null:
		title_label.text = shown.title_key
	set_pose(Pose.IDLE, true)


func has_timeline() -> bool:
	return animation_player != null and animation_player.has_animation(timeline)


## Plays the opening animation; the option is not settled until it ends.
func play_open() -> void:
	set_pose(Pose.IDLE, true)
	if animation_player != null and animation_player.has_animation(open_animation):
		_opening = true
		animation_player.play(open_animation)


func set_pose(wanted: Pose, instant: bool = false) -> void:
	pose = wanted
	if selected_frame != null:
		selected_frame.visible = wanted == Pose.FRONT or wanted == Pose.CHOSEN
	if not has_timeline():
		visible = wanted != Pose.DISMISSED
		modulate = back_modulate if wanted == Pose.BACK else Color.WHITE
		return
	_target = _time_of(wanted)
	if instant:
		_opening = false
		_time = _target
		_seek()


## Whether the option has reached the pose it was asked for.
func is_settled() -> bool:
	return not _opening and is_equal_approx(_time, _target)


func _time_of(wanted: Pose) -> float:
	match wanted:
		Pose.FRONT:
			return front_time
		Pose.BACK:
			return back_time
		Pose.CHOSEN:
			return chosen_time
		Pose.DISMISSED:
			return dismissed_time
	return idle_time


func _process(delta: float) -> void:
	if _opening:
		if animation_player.is_playing() and animation_player.assigned_animation == open_animation:
			return
		_opening = false
		_time = idle_time
		_seek()
	if not has_timeline() or is_equal_approx(_time, _target):
		return
	_time = move_toward(_time, _target, delta * speed)
	_seek()


func _seek() -> void:
	if animation_player.assigned_animation != timeline:
		animation_player.play(timeline)
		animation_player.pause()
	animation_player.seek(_time, true)


func _on_button_pressed() -> void:
	pressed.emit()
