class_name TBw2PlayerSavePreview
extends TStateSavePreview
## A save's player as Black 2 / White 2 draws them facing the foe: Nate's or Rosa's front sprite
## (`TBw2TrainerClasses.SPRITE_DIR`), standing, on `trainer`, beside the name, place and play time of
## `TStateSavePreview`. Rosa for a girl: the save's `player_gender`, written in its summary
## (`TGameState.show_in_summary`); a save made before that is read from its character sheet (a girl's
## are `rosa` ones, `TBw2PlayerLook`). Without the sprite imported, `picture` shows the sheet's
## standing frame.

const BOY_FRONT: String = "pkmn_trainer_nate"
const GIRL_FRONT: String = "pkmn_trainer_rosa"

## Shows the player's front sprite, standing. Optional.
@export var trainer: TBattleTrainerSprite


func show_save(slot_info: Dictionary) -> void:
	super.show_save(slot_info)
	var folder: String = front_folder(is_girl_save(summary))
	var shown: bool = trainer != null and not folder.is_empty() and trainer.setup(folder)
	if trainer != null:
		trainer.visible = shown
		if shown:
			trainer.play(TBattleTrainerSprite.STAND)
	if picture != null:
		picture.visible = not shown


## Whether the player of a save summary is a girl: its `player_gender` when the save wrote it, else
## its character sheet.
static func is_girl_save(state_summary: Dictionary) -> bool:
	var gender: int = TGameState.summary_var(state_summary, TBw2PlayerLook.GENDER_VAR, -1)
	if gender >= 0:
		return gender == 1
	return is_girl(str(state_summary.get("sheet", "")))


## Whether a saved character sheet is a girl's (its file name holds `TBw2PlayerLook.GIRL`).
static func is_girl(sheet_path: String) -> bool:
	return sheet_path.get_file().contains(TBw2PlayerLook.GIRL)


## The folder of the player's front sprite, "" when it was not imported.
static func front_folder(girl: bool) -> String:
	var folder: String = TBw2TrainerClasses.SPRITE_DIR.path_join(GIRL_FRONT if girl else BOY_FRONT)
	return folder if FileAccess.file_exists(folder.path_join("anim.json")) else ""
