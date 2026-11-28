class_name TBw2OverworldArt
extends RefCounted
## The overworld sprite of a Pokémon in a state of movement: walking, flying or surfing.
## A species has its walking sheet (`normal.png`, `shiny.png`, `female.png`, `female_shiny.png` in
## its overworld folder, as the party followers) and, optionally, one per state with the state's
## name in front: `fly.png`, `fly_shiny.png`, `fly_female.png`, `fly_female_shiny.png`, and the same
## for `surf` (the Pokémon itself on the water, no Surf mount under it). The species graphics editor
## and its bulk import write them. A state without its own sheet uses the walking one; a species without any
## uses its menu icon (both frames, every direction, at 32 pixels), as a stand-in until it gets one.
@warning_ignore_start("integer_division")

enum State { WALK, FLY, SURF }

const STATE_PREFIXES: PackedStringArray = ["", "fly", "surf"]
const ICON_DIRS: PackedStringArray = ["res://assets/bw2/pokemon/icons", "res://templates/pokebw2/assets/bw2/pokemon/icons"]
const SHEET_COLUMNS: int = 3
const SHEET_ROWS: int = 4
## The size of an icon frame on the map, as an overworld sprite's (Tessera's icons are drawn at 2x).
const ICON_SIDE: int = 32

static var _icon_sheets: Dictionary[String, Texture2D] = {}


## The file of a state's sheet for a variant (x shiny, y female): `fly_female_shiny.png`…; the walking
## state's are the followers' names.
static func file_name(state: State, variant: Vector2i) -> String:
	if state == State.WALK:
		return TBw2Followers.variant_file(variant)
	var name: String = STATE_PREFIXES[state]
	if variant.y == 1:
		name += "_female"
	if variant.x == 1:
		name += "_shiny"
	return name + ".png"


## The sheet of a species in a state ("" when it has none): its own, else the walking one.
static func sheet_path(species: String, state: State, shiny: bool = false, female: bool = false, base_species: String = "") -> String:
	if state != State.WALK:
		var ids: PackedStringArray = [BattleUtils.to_id(species)]
		if not base_species.is_empty() and BattleUtils.to_id(base_species) != ids[0]:
			ids.append(BattleUtils.to_id(base_species))
		for id: String in ids:
			for variant: Vector2i in TSpeciesSheets.variant_order(shiny, female):
				for dir: String in TBw2Followers.SHEET_DIRS:
					var path: String = dir.path_join(id).path_join(file_name(state, variant))
					if ResourceLoader.exists(path):
						return path
	return TBw2Followers.sheet_path(species, shiny, female, base_species)


## The character sheet of a Pokémon in a state: its overworld sheet, else its menu icon as one.
static func texture(pokemon: TPokemon, state: State) -> Texture2D:
	var path: String = sheet_path(pokemon.species, state, pokemon.shiny, pokemon.gender == "F", pokemon.base_species())
	if not path.is_empty():
		return TFollowers.load_sheet(path, TFollowers.FLAG_STRIP)
	return icon_sheet(pokemon.species, pokemon.shiny, pokemon.gender == "F")


## Whether a species has a sheet of its own for a state (not the walking fallback).
static func has_state(species: String, state: State) -> bool:
	if state == State.WALK:
		return not TBw2Followers.sheet_path(species).is_empty()
	return sheet_path(species, state) != TBw2Followers.sheet_path(species)


## A character sheet made from the menu icon: its two frames in every direction. Null when the
## species has no icon either.
static func icon_sheet(species: String, shiny: bool = false, female: bool = false) -> Texture2D:
	var key: String = "%s:%s:%s" % [species, shiny, female]
	if _icon_sheets.has(key):
		return _icon_sheets[key]
	var made: Texture2D = null
	for dir: String in ICON_DIRS:
		var path: String = TSpeciesSheets.icon_path(dir, species, shiny, female)
		if path.is_empty():
			continue
		var icon: Texture2D = load(path) as Texture2D
		if icon == null:
			continue
		var image: Image = icon.get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		var side: int = mini(image.get_width(), image.get_height())
		var frames: int = maxi(1, image.get_width() / side)
		if side > ICON_SIDE:
			image.resize(ICON_SIDE * frames, ICON_SIDE, Image.INTERPOLATE_NEAREST)
			side = ICON_SIDE
		var sheet: Image = Image.create_empty(side * SHEET_COLUMNS, side * SHEET_ROWS, false, Image.FORMAT_RGBA8)
		for row: int in SHEET_ROWS:
			for column: int in SHEET_COLUMNS:
				var frame: int = (column % 2) % frames
				sheet.blit_rect(image, Rect2i(frame * side, 0, side, side), Vector2i(column * side, row * side))
		made = ImageTexture.create_from_image(sheet)
		break
	_icon_sheets[key] = made
	return made
