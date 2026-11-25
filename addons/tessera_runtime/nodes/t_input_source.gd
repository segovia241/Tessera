class_name TInputSource
extends RefCounted
## Where a TesseraPlayer reads its input from. Subclass it for keyboards, touch pads, replays or AI.


func direction() -> int:
	return TDir.NONE


func run_held() -> bool:
	return false


func interact_pressed() -> bool:
	return false
