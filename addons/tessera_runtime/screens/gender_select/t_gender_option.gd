class_name TGenderOption
extends Resource
## One choice of the gender selection screen. A game offers other or more choices by saving
## resources of this class and listing them on the screen's `options` (or in `args.options`).

## What the screen returns when this choice is made.
@export var id: StringName = &""
## The name of the choice: a translation key.
@export var title_key: String = ""
## The question asked before accepting this choice: a translation key. Empty uses the screen's
## `default_confirm`, whose `{choice}` is the translated title.
@export var confirm_key: String = ""
## The picture of the choice.
@export var picture: Texture2D
## The picture while another choice is in front. Empty uses `picture`.
@export var picture_dim: Texture2D
