class_name TTypeInfo
extends Resource
## One Pokémon type: its Showdown name (`id`, e.g. "Electric"), its `sprite` (Black 2 / White 2's
## 32x12 badge with the name), its `icon` (the small slanted symbol) and its `color`.

@export var id: String = ""
@export var sprite: Texture2D
@export var icon: Texture2D
@export var color: Color = Color.WHITE
