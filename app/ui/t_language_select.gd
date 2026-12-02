class_name TLanguageSelect
extends OptionButton
## A picker of the game's languages (the Languages module, `TGameTexts.languages`: the columns of the
## project's `i18n/game.csv`), for editors that write a text in one language at a time (a trainer's
## lines, a Pokédex entry). The language chosen is shared by every picker while the app runs
## (`shared`), so moving between editors keeps it. Emits `language_chosen` with the code.

## A language was chosen: its code ("en", "es"...).
signal language_chosen(code: String)

## The language last chosen in any picker ("" before the first).
static var shared: String = ""

var project_dir: String = ""
## The codes listed, in order.
var codes: PackedStringArray = PackedStringArray()


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	fit_to_longest_item = false
	custom_minimum_size = Vector2(200, 0)
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tooltip_text = "APP_LANGUAGES_PICK_TIP"
	item_selected.connect(func(i: int) -> void:
		shared = codes[i]
		language_chosen.emit(codes[i]))
	refresh()


## Reads the game's languages again; keeps the one chosen when it is still there, else the shared one,
## else the editor's own language when the game has it, else the first.
func refresh() -> void:
	var keep: String = language()
	codes = TGameTexts.languages(project_dir)
	clear()
	for code: String in codes:
		add_item(TGameTexts.language_name(code))
	var wanted: String = keep if codes.has(keep) else shared
	if not codes.has(wanted):
		wanted = TranslationServer.get_locale().left(2)
	select(maxi(codes.find(wanted), 0))


## The code of the language chosen ("" when there is none).
func language() -> String:
	return codes[selected] if selected >= 0 and selected < codes.size() else ""


## Chooses a language by its code (no signal); false when the game does not have it.
func choose(code: String) -> bool:
	var at: int = codes.find(code)
	if at < 0:
		return false
	select(at)
	shared = code
	return true
