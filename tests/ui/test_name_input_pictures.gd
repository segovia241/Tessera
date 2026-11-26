extends TTest

const SHEET: String = "res://templates/pokebw2/assets/bw2/characters/nate.png"


func run() -> void:
	TGameBoot.ensure()
	check(TNameInput.has_picture_source("character") and TNameInput.has_picture_source("pokemon") and TNameInput.has_picture_source("species"), "picture sources: character, pokemon, species")
	await _test_player()
	await _test_nickname()
	await _test_species()


func _holder_child(screen: TNameInputScreen, type_name: String) -> Node:
	if screen.picture_holder == null:
		return null
	for child: Node in screen.picture_holder.get_children():
		if child.is_class(type_name) or (child.get_script() != null and (child.get_script() as Script).get_global_name() == type_name):
			return child
	return null


func _test_player() -> void:
	var screen: TNameInputScreen = TNameInput.ask_player_name(self, "", load(SHEET)) as TNameInputScreen
	check(screen != null, "player: the text entry opens")
	if screen == null:
		return
	var character: TCharacterPicture = _holder_child(screen, "TCharacterPicture") as TCharacterPicture
	check(character != null, "player: the character is shown")
	if character != null:
		var frames: Dictionary[int, bool] = {}
		for i: int in 90:
			await process_frame
			frames[character.shown_frame()] = true
		check(frames.size() >= 3, "player: it walks in place (frames %s)" % str(frames.keys()))
		check(frames.has(0) and frames.has(1) and frames.has(2), "player: facing down, standing and both steps")
	check_eq(screen.max_length, TNameInput.PLAYER_MAX_LENGTH, "player: seven letters, as B2W2")
	screen.close()
	await process_frame


func _test_nickname() -> void:
	var pokemon: TPokemon = TPokemon.create("pikachu", 10)
	pokemon.shiny = true
	var screen: TNameInputScreen = TBw2NameInput.ask_nickname(self, pokemon) as TNameInputScreen
	check(screen != null, "nickname: the text entry opens")
	if screen == null:
		return
	await process_frame
	var picture: TPokemonPicture = _holder_child(screen, "TPokemonPicture") as TPokemonPicture
	check(picture != null and picture.kind == TPokemonPicture.Kind.ICON, "nickname: the species icon is shown")
	if picture != null:
		check(picture.species == "Pikachu" and picture.shiny, "nickname: that Pokémon's icon, shiny")
	check(screen.prompt_label == null or screen.prompt_label.text.contains("Pikachu"), "nickname: the prompt names it (%s)" % (screen.prompt_label.text if screen.prompt_label != null else ""))
	screen.fill_from_picture()
	check_eq(screen.text, "Pikachu", "nickname: pressing the icon writes the species name")
	check_eq(screen.max_length, TNameInput.NICKNAME_MAX_LENGTH, "nickname: ten letters")
	var results: Array[Variant] = []
	screen.closed.connect(func(value: Variant) -> void: results.append(value))
	screen.close("Sparky")
	await process_frame
	check_eq(results, ["Sparky"] as Array[Variant], "nickname: the written name is the result")


func _test_species() -> void:
	var screen: TNameInputScreen = TGameScreens.open(self, TNameInputScreen.SCREEN_ID, {"species": "eevee"}) as TNameInputScreen
	await process_frame
	var picture: TPokemonPicture = _holder_child(screen, "TPokemonPicture") as TPokemonPicture if screen != null else null
	check(picture != null and picture.species == "Eevee", "species: an icon from a species name")
	if screen != null:
		screen.close()
	var plain: TNameInputScreen = TGameScreens.open(self, TNameInputScreen.SCREEN_ID, {}) as TNameInputScreen
	await process_frame
	check(plain != null and plain.picture_holder != null and plain.picture_holder.get_child_count() <= 2, "no picture asked: nothing added")
	if plain != null:
		plain.close()
	await process_frame
