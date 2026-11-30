class_name TBattleLayout
extends Node2D
## A set of slots for one battle size: `per_side` Pokémon on each side (1 singles, 2 doubles). Its
## `TBattleSlot` children are the places on the field and `hud` holds their HP boxes. The scene shows
## the layout that matches the battle and hides the others; add a layout to support another size.

@export_range(1, 3) var per_side: int = 1
@export var hud: Control
## The foe's trainer while a trainer battle opens (`TBattleTrainerSprite`); none: no trainer shows.
@export var foe_trainer: TBattleTrainerSprite


func slots() -> Array[TBattleSlot]:
	var result: Array[TBattleSlot] = []
	for child: Node in get_children():
		var slot: TBattleSlot = child as TBattleSlot
		if slot != null:
			result.append(slot)
	return result


func set_shown(on: bool) -> void:
	visible = on
	if hud != null:
		hud.visible = on
