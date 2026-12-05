class_name TBw2PlayerSavePreview
extends TStateSavePreview
## A save's player as Black 2 / White 2 draws them facing the foe: Nate's or Rosa's front sprite
## (`TBw2TrainerClasses.SPRITE_DIR`), standing, on `trainer`, beside the name, place and play time of
## `TStateSavePreview`. Rosa when the saved character sheet is one of hers (`TBw2PlayerLook` gives a
## girl `rosa` sheets); without the sprite imported, `picture` shows the sheet's standing frame.

const BOY_FRONT: String = "pkmn_trainer_nate"
const GIRL_FRONT: String = "pkmn_trainer_rosa"

## Shows the player's front sprite, standing. Optional.
@export var trainer: TBattleTrainerSprite


func show_save(slot_info: Dictionary) -> void:
	super.show_save(slot_info)
	var folder: String = front_folder(is_girl(str(summary.get("sheet", ""))))
	var shown: bool = trainer != null and not folder.is_empty() and trainer.setup(folder)
	if trainer != null:
		trainer.visible = shown
		if shown:
			trainer.play(TBattleTrainerSprite.STAND)
	if picture != null:
		picture.visible = not shown


## Whether a saved character sheet is a girl's (its file name holds `TBw2PlayerLook.GIRL`).
static func is_girl(sheet_path: String) -> bool:
	return sheet_path.get_file().contains(TBw2PlayerLook.GIRL)


## The folder of the player's front sprite, "" when it was not imported.
static func front_folder(girl: bool) -> String:
	var folder: String = TBw2TrainerClasses.SPRITE_DIR.path_join(GIRL_FRONT if girl else BOY_FRONT)
	return folder if FileAccess.file_exists(folder.path_join("anim.json")) else ""
