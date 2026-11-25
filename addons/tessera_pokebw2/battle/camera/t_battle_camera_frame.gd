class_name TBattleCameraFrame
extends Resource
## One framing of the battle stage: the stage point shown at the centre of the screen (`focus`, in
## stage coordinates, (320, 180) at the default framing) and the `zoom`. The camera only moves the
## stage node; the HUD never moves.

@export var focus: Vector2 = Vector2(320.0, 180.0)
@export_range(0.1, 4.0, 0.001) var zoom: float = 1.0


static func make(value_focus: Vector2, value_zoom: float) -> TBattleCameraFrame:
	var frame: TBattleCameraFrame = TBattleCameraFrame.new()
	frame.focus = value_focus
	frame.zoom = value_zoom
	return frame


## The frame as the mover's state: focus x, focus y, zoom.
func to_state() -> Vector3:
	return Vector3(focus.x, focus.y, zoom)
