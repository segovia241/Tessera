class_name TBattleCameraShots
extends Resource
## The 2D frames of Black 2 / White 2's camera presets for each battle size, projected from the
## game's 3D rig by `tools/pokebw2/battle/build_battle_camera.gd` onto the slot markers of
## `battle_scene.tscn`. Edit any frame in the inspector to retune a shot. Keys: `default`,
## `single_player`, `single_enemy`, and in doubles also `player_1`, `enemy_1`, `player_2`,
## `enemy_2`, `wide` (see `TBattleCameraRig`). A missing key falls back to the projection.

@export var singles: Dictionary[StringName, TBattleCameraFrame] = {}
@export var doubles: Dictionary[StringName, TBattleCameraFrame] = {}


func frame(per_side: int, shot: StringName) -> TBattleCameraFrame:
	var table: Dictionary[StringName, TBattleCameraFrame] = singles if per_side <= 1 else doubles
	return table.get(shot, null)
