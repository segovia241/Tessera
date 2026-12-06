class_name TBattleRaidShield
extends Control
## A raid foe's barrier, shown by its HP box (`TBattleHpBox.raid_shield`): one node per segment, as
## Sword / Shield's Max Raid Battles show it (B2W2 has no raids). Every segment is a node of the
## scene, listed in `segments` in order; the script only shows, flashes and hides them, so a design
## may have as many as it wants (a barrier never shows more than there are). Hidden until raised.

@export var segments: Array[Control] = []
## Seconds for each segment to appear, one after the other `appear_stagger` seconds apart.
@export var appear_time: float = 0.2
@export var appear_stagger: float = 0.06
## Seconds a breaking segment takes to flash `break_flash`, fall `break_drop` pixels and fade.
@export var break_time: float = 0.3
@export var break_drop: float = 6.0
@export var break_flash: Color = Color(2.0, 2.0, 2.0, 1.0)
## Sounds when the barrier goes up and when segments break; empty plays nothing.
@export var appear_sound: AudioStream
@export var break_sound: AudioStream

var _rest: Array[Vector2] = []
var _shown: int = 0


func _ready() -> void:
	for segment: Control in segments:
		_rest.append(segment.position if segment != null else Vector2.ZERO)
	clear()


## How many segments are standing.
func standing() -> int:
	return _shown


## Shows the first `count` segments, one after the other.
func raise(count: int) -> void:
	_shown = clampi(count, 0, segments.size())
	visible = _shown > 0
	var last: Tween = null
	for i: int in segments.size():
		var segment: Control = segments[i]
		if segment == null:
			continue
		segment.position = _rest[i]
		segment.visible = i < _shown
		if i >= _shown:
			continue
		segment.modulate = Color(1.0, 1.0, 1.0, 0.0)
		last = create_tween()
		last.tween_interval(appear_stagger * i)
		last.tween_property(segment, "modulate", Color.WHITE, appear_time)
	if appear_sound != null and _shown > 0:
		TAudio.play_ui(appear_sound)
	if last != null:
		await last.finished


## Breaks the segments past the first `left`: they flash, fall and fade; with none left the barrier
## is hidden.
func break_to(left: int) -> void:
	left = clampi(left, 0, _shown)
	if left == _shown:
		return
	if break_sound != null:
		TAudio.play_ui(break_sound)
	var last: Tween = null
	for i: int in range(left, _shown):
		var segment: Control = segments[i]
		if segment == null:
			continue
		last = create_tween()
		last.tween_property(segment, "modulate", break_flash, break_time * 0.3)
		last.tween_property(segment, "modulate", Color(1.0, 1.0, 1.0, 0.0), break_time * 0.7)
		last.parallel().tween_property(segment, "position:y", _rest[i].y + break_drop, break_time * 0.7)
	_shown = left
	if last != null:
		await last.finished
	for i: int in range(left, segments.size()):
		if segments[i] != null:
			segments[i].visible = false
	visible = _shown > 0


func clear() -> void:
	_shown = 0
	visible = false
	for i: int in segments.size():
		if segments[i] != null:
			segments[i].visible = false
			segments[i].position = _rest[i]
