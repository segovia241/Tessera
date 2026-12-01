extends TTest
## The project's trainers (`TBw2Trainers.DIR/<id>.json`): a Pokémon's fields as B2W2's trainer
## Pokémon (held item, ability, gender, difficulty as IVs, moves), what is left to chance the same
## every battle, "Species level" entries still read, and a map character battling with one.

const ID: String = "zz_test_trainer"


func run() -> void:
	TGameBoot.ensure()
	var dir: String = ProjectSettings.globalize_path(TBw2Trainers.DIR)
	var made_dir: bool = not DirAccess.dir_exists_absolute(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var file: String = dir.path_join(ID + ".json")
	var out: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	var lines: Translation = Translation.new()
	lines.locale = TranslationServer.get_locale()
	lines.add_message("TRAINER_ZZ_TEST_TRAINER_BEFORE_BATTLE", "Let's battle!")
	TranslationServer.add_translation(lines)
	out.store_string(JSON.stringify({"name": "Ace Shelly", "class": "lass", "double": false, "money": 15, "defeat": "Oh.",
		"messages": {"BEFORE_BATTLE": "TRAINER_ZZ_TEST_TRAINER_BEFORE_BATTLE", "FIRST_DAMAGE": "TRAINER_ZZ_TEST_TRAINER_FIRST_DAMAGE"},
		"party": [
			{"species": "Pikachu", "level": 20, "item": "oranberry", "ability": "lightningrod", "gender": "F", "difficulty": 255,
				"moves": ["thundershock", "quickattack"]},
			{"species": "Rattata", "level": 12, "difficulty": 0},
			"Pidgey 9",
			{"species": "Nothingmon", "level": 5},
		]}))
	out.close()
	var trainer: Dictionary = TBw2Trainers.from_file(ID)
	var party: Array = trainer.get("party", []) as Array
	check(trainer.get("name") == "Ace Shelly" and int(trainer.get("money", 0)) == 15 and trainer.get("class") == "lass", "a trainer file: its name, class and money")
	check(trainer.get("intro") == "Let's battle!" and trainer.get("defeat") == "Oh.", "its line before the battle from the game's texts; an older defeat text kept")
	check((trainer.get("messages", {}) as Dictionary).has("FIRST_DAMAGE"), "its other lines' keys for the battle")
	check_eq(party.size(), 3, "its team, an unknown species left out")
	var pikachu: TPokemon = party[0] as TPokemon if party.size() > 0 else null
	check(pikachu != null and pikachu.level == 20 and pikachu.item == "oranberry" and pikachu.ability == "lightningrod" and pikachu.gender == "F",
		"a Pokémon's level, held item, ability and gender")
	check(pikachu != null and pikachu.moves == PackedStringArray(["thundershock", "quickattack"]) and pikachu.move_pp.size() == 2, "its moves, with their PP")
	check(pikachu != null and pikachu.ivs["atk"] == 31 and pikachu.hp == pikachu.max_hp(), "difficulty 255: every IV 31, full HP")
	var rattata: TPokemon = party[1] as TPokemon if party.size() > 1 else null
	check(rattata != null and rattata.ivs["spe"] == 0 and rattata.moves.size() > 0, "difficulty 0: IVs 0; no moves given, the ones of its level")
	var pidgey: TPokemon = party[2] as TPokemon if party.size() > 2 else null
	check(pidgey != null and pidgey.species == "Pidgey" and pidgey.level == 9, "\"Species level\" still reads")
	var again: Array = TBw2Trainers.from_file(ID).get("party", []) as Array
	check(again.size() == 3 and (again[1] as TPokemon).nature == rattata.nature and (again[1] as TPokemon).ability == rattata.ability,
		"what is left to chance is the same every battle")
	check(TBw2Trainers.from_file("zz_no_such_trainer").is_empty(), "no file, no trainer")
	var map: TesseraMap = TesseraMap.new()
	var actor: TesseraActor = TesseraActor.new()
	actor.name = "Shelly"
	map.add_child(actor)
	var component: TBw2FieldEvent = TBw2FieldEvent.new()
	component.name = "Pokemon"
	component.kind = TBw2FieldEvent.Kind.TRAINER
	component.trainer_id = ID
	component.trainer_name = "Not used"
	actor.add_child(component)
	var found: Dictionary = TBw2Trainers.from_actor(actor, map)
	check(found.get("name") == "Ace Shelly" and (found.get("party", []) as Array).size() == 3 and str(found.get("key", "")).ends_with(":Shelly"),
		"a map character with a trainer of the project battles with it, beaten by its own key")
	map.free()
	TranslationServer.remove_translation(lines)
	DirAccess.remove_absolute(file)
	if made_dir:
		DirAccess.remove_absolute(dir)
		var parent: String = dir.get_base_dir()
		if DirAccess.get_files_at(parent).is_empty() and DirAccess.get_directories_at(parent).is_empty():
			DirAccess.remove_absolute(parent)
