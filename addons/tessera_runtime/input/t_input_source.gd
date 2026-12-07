class_name TInputSource
extends RefCounted
## Where a TesseraPlayer reads its input from. Subclass it for keyboards, touch pads, replays or AI.


func direction() -> int:
	return TDir.NONE


func run_held() -> bool:
	return false


## Whether the player holds the button that sneaks (a slow walk wild Pokémon do not notice).
func sneak_held() -> bool:
	return false


func interact_pressed() -> bool:
	return false
