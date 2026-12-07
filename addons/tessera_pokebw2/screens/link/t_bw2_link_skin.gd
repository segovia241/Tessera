class_name TBw2LinkSkin
extends Resource
## A look of the connection screen (`TBw2LinkScreen.skins`), as the C-Gear's skins: the pictures
## it puts on nodes of the screen. Black 2 / White 2 change the C-Gear's colours and markers while
## customizing it (`c_gear_sw.c`, CGearSw_TouchEdit); a game lists its own looks here.

## The text key of its name, shown in the picker.
@export var name_key: String = ""
## What the picker shows of it.
@export var preview: Texture2D
## The picture of each node, by its path from the screen's root (a `TextureRect`, a `Sprite2D`, a
## `NinePatchRect`: any node with a `texture`).
@export var textures: Dictionary[NodePath, Texture2D] = {}
