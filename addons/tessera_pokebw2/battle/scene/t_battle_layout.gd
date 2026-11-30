class_name TBattleLayout
extends Node2D
## A set of slots for one battle size: `per_side` Pokémon on each side (1 singles, 2 doubles). Its
## `TBattleSlot` children are the places on the field and `hud` holds their HP boxes. The scene shows
## the layout that matches the battle and hides the others; add a layout to support another size.

@export_range(1, 3) var per_side: int = 1
@export var hud: Control
## The foe's trainer while a trainer battle opens (`TBattleTrainerSprite`); none: no trainer shows.
@export var foe_trainer: TBattleTrainerSprite
## The two foe trainers of a battle against two at once (B2W2's places 11 and 13): the first, whose
## Pokémon takes the first slot, and the second.
@export var foe_pair: Array[TBattleTrainerSprite] = []
## The player's trainer, seen from behind, while it sends out its first Pokémon (B2W2's place 8,
## effects 0x232 and 0x234); none: no trainer shows.
@export var near_trainer: TBattleTrainerSprite
## The second player's back sprite in a team battle (two players against the computer): the
## partner on the right throws its own Pokémon (the near "b" place), `near_trainer` the left one's.
@export var near_partner: TBattleTrainerSprite


## A foe trainer still standing on the field (the one that throws next), or null.
func standing_trainer() -> Node2D:
	for trainer: TBattleTrainerSprite in [foe_trainer] + foe_pair:
		if trainer != null and trainer.visible:
			return trainer
	return null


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
