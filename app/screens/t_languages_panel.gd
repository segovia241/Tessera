class_name TLanguagesPanel
extends VBoxContainer
## The editor's Languages module: the languages of the game (`TGameTexts`: the columns of the
## project's `i18n/game.csv`, which the game imports as its translations), each with its name, code
## and how many of the game's texts it has; Add language (a common one from the list, or any code
## Godot knows) and Remove (with every text in it; not the last one). The first is the language the
## others fall back to. Every editor that writes a text per language picks among these
## (`TLanguageSelect`).

## The languages changed.
signal changed

## Languages offered in Add language, before any code typed.
const COMMON: PackedStringArray = ["en", "es", "fr", "de", "it", "pt", "pt_BR", "ja", "ko", "zh_CN", "zh_TW", "ru", "pl", "nl", "tr", "ar"]

var project_dir: String = ""
var _rows: VBoxContainer = null


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var head: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var mark: TextureRect = TextureRect.new()
	mark.texture = TIcons.texture(&"info")
	mark.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(mark)
	var title: Label = TUi.label("APP_LANGUAGES_TAB", TTokens.CARD_TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var add: Button = TUi.button("APP_LANGUAGES_ADD", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(ask_add)
	head.add_child(add)
	box.add_child(head)
	box.add_child(TUi.wrapped_label("APP_LANGUAGES_HINT", TTokens.CAPTION))
	_rows = TUi.vbox(TTokens.SPACE_XS)
	box.add_child(_rows)
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	var inner: MarginContainer = TUi.margin(TTokens.SPACE_M)
	card.add_child(inner)
	inner.add_child(box)
	add_child(card)
	refresh()


## The game's languages.
func languages() -> PackedStringArray:
	return TGameTexts.languages(project_dir)


## Adds a language; returns an error (`ERR_ALREADY_EXISTS`, `ERR_INVALID_PARAMETER`) or OK.
func add_language(code: String) -> Error:
	var result: Error = TGameTexts.add_language(project_dir, code)
	if result == OK:
		changed.emit()
		refresh()
	return result


## Removes a language and its texts; not the last one.
func remove_language(code: String) -> Error:
	var result: Error = TGameTexts.remove_language(project_dir, code)
	if result == OK:
		changed.emit()
		refresh()
	return result


## Lists the languages: name and code, how many texts it has, Remove.
func refresh() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var codes: PackedStringArray = languages()
	for i: int in codes.size():
		var code: String = codes[i]
		var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
		row.custom_minimum_size = Vector2(0, 40)
		var shown: Label = TUi.label(TGameTexts.language_name(code), TTokens.BODY_STRONG)
		shown.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		shown.custom_minimum_size = Vector2(240, 0)
		row.add_child(shown)
		var counts: PackedInt32Array = TGameTexts.filled(project_dir, code)
		var texts: Label = TUi.label(tr("APP_LANGUAGES_TEXTS").format({"filled": counts[0], "total": counts[1]}), TTokens.SECONDARY_TEXT)
		texts.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		if i == 0:
			row.add_child(TUi.label("APP_LANGUAGES_FIRST", TTokens.CAPTION))
		var remove: TIconButton = TIconButton.new()
		remove.icon_name = &"trash"
		remove.tooltip_text = "APP_LANGUAGES_REMOVE"
		remove.disabled = codes.size() <= 1
		remove.pressed.connect(func() -> void: ask_remove(code))
		row.add_child(remove)
		_rows.add_child(row)


func ask_add() -> TDialog:
	var dialog: TDialog = TDialog.new()
	dialog.title = "APP_LANGUAGES_ADD"
	var common: OptionButton = OptionButton.new()
	common.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var offered: PackedStringArray = PackedStringArray()
	for code: String in COMMON:
		if not languages().has(code):
			common.add_item(TGameTexts.language_name(code))
			offered.append(code)
	common.add_item(tr("APP_LANGUAGES_OTHER"))
	dialog.content.add_child(common)
	var typed: LineEdit = LineEdit.new()
	typed.placeholder_text = "APP_LANGUAGES_CODE"
	typed.visible = offered.is_empty()
	dialog.content.add_child(typed)
	common.item_selected.connect(func(i: int) -> void: typed.visible = i >= offered.size())
	var problem: Label = TUi.label("", TTokens.CAPTION)
	problem.modulate = Color(1.0, 0.55, 0.55)
	dialog.content.add_child(problem)
	dialog.add_action("UI_CANCEL", TTokens.SECONDARY_BUTTON, true)
	dialog.add_action("APP_LANGUAGES_ADD", TTokens.PRIMARY_BUTTON).pressed.connect(func() -> void:
		var code: String = offered[common.selected] if common.selected < offered.size() else typed.text
		var result: Error = add_language(code)
		if result == ERR_ALREADY_EXISTS:
			problem.text = tr("APP_LANGUAGES_EXISTS")
		elif result != OK:
			problem.text = tr("APP_LANGUAGES_UNKNOWN")
		else:
			dialog.close())
	dialog.open(self)
	return dialog


func ask_remove(code: String) -> TConfirmDialog:
	var counts: PackedInt32Array = TGameTexts.filled(project_dir, code)
	var d: TConfirmDialog = TConfirmDialog.ask(self, tr("APP_LANGUAGES_REMOVE"), tr("APP_LANGUAGES_REMOVE_ASK").format({"language": TGameTexts.language_name(code), "filled": counts[0]}), tr("APP_LANGUAGES_REMOVE"), true)
	d.confirmed.connect(func() -> void: remove_language(code))
	return d
