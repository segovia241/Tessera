class_name TBw2PlayerLook
extends RefCounted
## The player's look by the save's `player_gender` (0 boy, 1 girl): on each map, a girl's local
## player gets each sheet with `BOY` in its file name swapped for `GIRL`'s (`nate.png` to `rosa.png`,
## `nate_surf.png` to `rosa_surf.png`; the poses follow the sheet's name).

const GENDER_VAR: StringName = &"player_gender"
const BOY: String = "nate"
const GIRL: String = "rosa"


static func register() -> void:
	TMapTravel.events().map_entered.connect(on_map_entered)
	TGameState.show_in_summary(GENDER_VAR)


static func on_map_entered(map: TesseraMap, _entry: int) -> void:
	if map == null or TSave.state().get_var(GENDER_VAR) != 1:
		return
	for player: TesseraPlayer in map.get_players():
		player.sheet = swapped(player.sheet)
		player.surf_sheet = swapped(player.surf_sheet)


static func swapped(texture: Texture2D) -> Texture2D:
	if texture == null or not texture.resource_path.get_file().contains(BOY):
		return texture
	var path: String = texture.resource_path.get_base_dir().path_join(texture.resource_path.get_file().replace(BOY, GIRL))
	return load(path) as Texture2D if ResourceLoader.exists(path) else texture
