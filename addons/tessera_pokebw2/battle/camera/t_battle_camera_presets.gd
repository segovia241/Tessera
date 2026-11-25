class_name TBattleCameraPresets
extends RefCounted
## `BtlvEffvm_CmdCameraMovePreset` (`btlv_effvm.c`): which shot a preset id means for an attacker,
## a defender (B2W2 view positions, `TBattleCameraRig.POS_*`), the move's target and the battle
## size. Pure: `resolve` returns a shot name, `SAVED`, `NONE` (no camera move) or `FLAT` (no move,
## sprites set flat).

const SINGLE_PLAYER: int = 0
const SINGLE_ENEMY: int = 1
const PLAYER_1: int = 2
const ENEMY_1: int = 3
const PLAYER_2: int = 4
const ENEMY_2: int = 5
const DEFAULT: int = 8
const ATTACKER: int = 9
const ATTACKER_ALT: int = 10
const DEFENDER: int = 11
const DEFENDER_ALT: int = 12
const SAVED_PRESET: int = 13
const WIDE: int = 14
const ATTACKER_SLOT: int = 15
const DEFENDER_SLOT: int = 16
const DEFAULT_ALT: int = 17
const WIDE_OR_FLAT: int = 20
const ATTACKER_SIDE: int = 21

## `MOVE_TARGET_*` of B2W2's move data.
const TARGET_SELECTED: int = 0
const TARGET_USER_OR_ALLY: int = 1
const TARGET_ALLY: int = 2
const TARGET_FOE: int = 3
const TARGET_ALL_ADJACENT: int = 4
const TARGET_ADJACENT_FOES: int = 5
const TARGET_USER_PARTY: int = 6
const TARGET_USER: int = 7
const TARGET_ALL: int = 8
const TARGET_RANDOM_FOE: int = 9
const TARGET_FIELD: int = 10
const TARGET_FOE_SIDE: int = 11
const TARGET_USER_SIDE: int = 12
const TARGET_DEPENDS: int = 13

const NONE: StringName = &""
const SAVED: StringName = &"saved"
const FLAT: StringName = &"flat"


## Showdown's move target to B2W2's.
static func target_of(showdown_target: String) -> int:
	match showdown_target:
		"adjacentAllyOrSelf":
			return TARGET_USER_OR_ALLY
		"adjacentAlly":
			return TARGET_ALLY
		"adjacentFoe":
			return TARGET_FOE
		"allAdjacent":
			return TARGET_ALL_ADJACENT
		"allAdjacentFoes":
			return TARGET_ADJACENT_FOES
		"allyTeam":
			return TARGET_USER_PARTY
		"self":
			return TARGET_USER
		"all":
			return TARGET_ALL
		"randomNormal":
			return TARGET_RANDOM_FOE
		"foeSide":
			return TARGET_FOE_SIDE
		"allySide", "allies":
			return TARGET_USER_SIDE
		"scripted":
			return TARGET_DEPENDS
	return TARGET_SELECTED


## Whether a preset keeps the sprites as they are and makes them flat once the camera stops
## (`cameraReset`); the others put them in depth mode (`BtlvEffvm_ResetMcss`).
static func is_reset(preset: int) -> bool:
	return preset == DEFAULT or preset == ATTACKER_SLOT or preset == DEFENDER_SLOT or preset == WIDE or preset == DEFAULT_ALT


static func resolve(preset: int, attacker: int, defender: int, target: int, doubles: bool, saved: bool = false) -> StringName:
	var kind: int = preset
	if kind == SAVED_PRESET and not saved:
		kind = DEFAULT
	match kind:
		ATTACKER_SLOT, DEFENDER_SLOT:
			if not doubles:
				return NONE
			var battler: int = attacker if kind == ATTACKER_SLOT else defender
			match battler:
				TBattleCameraRig.POS_PLAYER_1:
					kind = PLAYER_1
				TBattleCameraRig.POS_PLAYER_2:
					kind = PLAYER_2
				TBattleCameraRig.POS_ENEMY_1, TBattleCameraRig.POS_ENEMY_2:
					kind = DEFAULT
				_:
					return NONE
		WIDE:
			if not doubles:
				return NONE
		WIDE_OR_FLAT:
			if not doubles:
				return FLAT
			kind = WIDE
		ATTACKER_SIDE:
			if not doubles:
				kind = attacker
			elif attacker & 1:
				kind = SINGLE_ENEMY
			else:
				kind = WIDE
		DEFAULT_ALT:
			kind = DEFAULT
		ATTACKER, ATTACKER_ALT:
			kind = attacker
		DEFENDER, DEFENDER_ALT:
			kind = _defender_shot(attacker, defender, target, doubles)
	return shot_of(kind)


static func _defender_shot(attacker: int, defender: int, target: int, doubles: bool) -> int:
	var foe_side: int = (attacker & 1) ^ 1
	match target:
		TARGET_SELECTED, TARGET_USER_OR_ALLY, TARGET_ALLY, TARGET_FOE:
			return foe_side if defender == TBattleCameraRig.POS_NONE else defender
		TARGET_ADJACENT_FOES, TARGET_USER, TARGET_RANDOM_FOE, TARGET_DEPENDS:
			return foe_side if defender == TBattleCameraRig.POS_NONE else defender
		TARGET_FOE_SIDE:
			return foe_side
		TARGET_USER_PARTY, TARGET_USER_SIDE:
			return attacker & 1
		TARGET_ALL_ADJACENT, TARGET_ALL, TARGET_FIELD:
			return WIDE if doubles else foe_side
	return DEFENDER


static func shot_of(kind: int) -> StringName:
	match kind:
		SINGLE_PLAYER:
			return TBattleCameraRig.SHOT_SINGLE_PLAYER
		SINGLE_ENEMY:
			return TBattleCameraRig.SHOT_SINGLE_ENEMY
		PLAYER_1:
			return TBattleCameraRig.SHOT_PLAYER_1
		ENEMY_1:
			return TBattleCameraRig.SHOT_ENEMY_1
		PLAYER_2:
			return TBattleCameraRig.SHOT_PLAYER_2
		ENEMY_2:
			return TBattleCameraRig.SHOT_ENEMY_2
		SAVED_PRESET:
			return SAVED
		WIDE:
			return TBattleCameraRig.SHOT_WIDE
	return TBattleCameraRig.SHOT_DEFAULT
