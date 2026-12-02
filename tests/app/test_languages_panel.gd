extends TTest
## The game's languages (`TGameTexts`: the columns of `i18n/game.csv`), the editor's Languages module
## (`TLanguagesPanel`) and the language picker (`TLanguageSelect`) that the trainers' lines use.

var project: String = ""


func run() -> void:
	project = OS.get_environment("HOME").path_join(".cache/tessera_tests/languages_panel")
	TProjectService.delete_dir(project)
	DirAccess.make_dir_recursive_absolute(project.path_join("i18n"))
	TGameTexts.set_texts(project, "GAME_HELLO", {"en": "Hello", "es": "Hola"} as Dictionary[String, String])
	var panel: TLanguagesPanel = TLanguagesPanel.new(project)
	root.add_child(panel)
	check_eq(panel.languages(), PackedStringArray(["en", "es"]), "the game's languages: the columns of game.csv")
	check_eq(panel.add_language("fr"), OK, "French added")
	check_eq(panel.add_language("fr"), ERR_ALREADY_EXISTS, "not twice")
	check_eq(panel.add_language("zz_nope"), ERR_INVALID_PARAMETER, "not a code Godot does not know")
	check_eq(TGameTexts.languages(project), PackedStringArray(["en", "es", "fr"]), "written as a new column")
	check(TGameTexts.texts(project, "GAME_HELLO") == {"en": "Hello", "es": "Hola", "fr": ""}, "the texts keep theirs, French empty")
	check_eq(TGameTexts.filled(project, "es"), PackedInt32Array([1, 1]), "how many texts a language has")
	var picker: TLanguageSelect = TLanguageSelect.new(project)
	root.add_child(picker)
	check_eq(picker.codes, PackedStringArray(["en", "es", "fr"]), "the picker lists the game's languages")
	check(picker.choose("fr") and picker.language() == "fr" and TLanguageSelect.shared == "fr", "a language chosen, shared")
	var other: TLanguageSelect = TLanguageSelect.new(project)
	check_eq(other.language(), "fr", "a new picker starts on the shared one")
	check_eq(panel.remove_language("es"), OK, "Spanish removed")
	check(TGameTexts.texts(project, "GAME_HELLO") == {"en": "Hello", "fr": ""}, "with its texts")
	panel.remove_language("fr")
	check_eq(panel.remove_language("en"), ERR_UNAVAILABLE, "the last language stays")
	picker.refresh()
	check(picker.codes == PackedStringArray(["en"]) and picker.language() == "en", "the picker follows")
	picker.queue_free()
	other.free()
	panel.queue_free()
	TLanguageSelect.shared = ""
	await process_frame
	TProjectService.delete_dir(project)
