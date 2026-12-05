class_name TKuroniaPartyOverMenu
extends Node
## Lets Kuronia's party screen be the pause menu's second state: opened right over the screen
## `menu_screen_id`, it stops covering it (not opaque) and hides `own_background`, so the menu's
## background stays and only its entries change. Opened over anything else it keeps its own
## background. Put it inside the party screen.

@export var menu_screen_id: StringName = &"start_menu"
## What the party screen draws behind everything when it stands on its own.
@export var own_background: Array[CanvasItem] = []


func _ready() -> void:
	var screen: TGameScreen = get_parent() as TGameScreen
	var stack: Array[TGameScreen] = TGameScreens.stack()
	var index: int = stack.find(screen)
	if screen == null or index < 1 or stack[index - 1].screen_id != menu_screen_id:
		return
	screen.opaque = false
	for node: CanvasItem in own_background:
		if node != null:
			node.visible = false
