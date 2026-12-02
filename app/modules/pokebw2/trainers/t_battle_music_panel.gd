class_name TBattleMusicPanel
extends VBoxContainer
## The Trainers module's Music tab: the tracks the trainer classes may choose, one card per kind
## (spotting the player, battle, victory; `TBattleMusicFiles`). Each track can be listened to, shows
## how many classes use it and can be taken out; Add offers Tessera's tracks and the project's music,
## Import file copies an audio file into the project. Every change is written at once.

## The offered tracks changed.
signal changed

const TITLES: Dictionary[String, String] = {"eye": "APP_BATTLE_MUSIC_EYE", "battle": "APP_BATTLE_MUSIC_BATTLE", "win": "APP_BATTLE_MUSIC_WIN"}
const HINTS: Dictionary[String, String] = {"eye": "APP_BATTLE_MUSIC_EYE_HINT", "battle": "APP_BATTLE_MUSIC_BATTLE_HINT", "win": "APP_BATTLE_MUSIC_WIN_HINT"}

var project_dir: String = ""
## The editor's player for listening to a track.
var player: AudioStreamPlayer = null
## The track playing ("" for none), as "kind:track".
var playing: String = ""
var _cards: HBoxContainer = null


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hint: Label = TUi.label("APP_BATTLE_MUSIC_INTRO", TTokens.CAPTION)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(hint)
	_cards = TUi.hbox(TTokens.SPACE_M)
	_cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_cards)
	player = AudioStreamPlayer.new()
	player.finished.connect(func() -> void:
		playing = ""
		rebuild())
	add_child(player)
	rebuild()


func rebuild() -> void:
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for kind: String in TBattleMusicFiles.KINDS:
		_cards.add_child(_kind_card(kind))


## Offers a track for `kind` and shows it.
func add_track(kind: String, track: String) -> Error:
	var result: Error = TBattleMusicFiles.add(project_dir, kind, track)
	rebuild()
	changed.emit()
	return result


## Stops offering a track for `kind`.
func remove_track(kind: String, track: String) -> Error:
	if playing == kind + ":" + track:
		stop()
	var result: Error = TBattleMusicFiles.remove(project_dir, kind, track)
	rebuild()
	changed.emit()
	return result


## Copies an audio file into the project and offers it for `kind`; returns its track.
func import_file(kind: String, file: String) -> String:
	var track: String = TBattleMusicFiles.import_file(project_dir, kind, file)
	rebuild()
	changed.emit()
	return track


## Plays a track in the editor (or stops it when it is the one playing).
func toggle_play(kind: String, track: String) -> void:
	if playing == kind + ":" + track:
		stop()
		return
	player.stop()
	player.stream = TBattleMusicFiles.stream(project_dir, track)
	playing = kind + ":" + track if player.stream != null else ""
	if player.stream != null:
		player.play()
	rebuild()


func stop() -> void:
	player.stop()
	playing = ""
	rebuild()


func _kind_card(kind: String) -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	box.name = "Kind_" + kind
	var title: Label = TUi.label(TITLES[kind], TTokens.CARD_TITLE)
	box.add_child(title)
	var hint: Label = TUi.label(HINTS[kind], TTokens.CAPTION)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rows: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	box.add_child(scroll)
	var used: Dictionary[String, int] = TBattleMusicFiles.usage(project_dir, kind)
	var tracks: PackedStringArray = TBattleMusicFiles.configured(project_dir, kind)
	if tracks.is_empty():
		var empty: Label = TUi.label("APP_BATTLE_MUSIC_EMPTY", TTokens.CAPTION)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(empty)
	for track: String in tracks:
		rows.add_child(_track_row(kind, track, used.get(track, 0)))
	var actions: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var add: MenuButton = MenuButton.new()
	add.name = "Add_" + kind
	add.text = "APP_BATTLE_MUSIC_ADD"
	add.icon = TIcons.texture(&"plus", 16)
	add.flat = false
	add.theme_type_variation = TTokens.SECONDARY_BUTTON
	var choices: PackedStringArray = TBattleMusicFiles.available(project_dir, kind)
	var popup: PopupMenu = add.get_popup()
	popup.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for track: String in choices:
		popup.add_item(_shown(track))
	add.disabled = choices.is_empty()
	popup.index_pressed.connect(func(i: int) -> void: add_track.call_deferred(kind, choices[i]))
	actions.add_child(add)
	var import_button: Button = TUi.button("APP_BATTLE_MUSIC_IMPORT", TTokens.SECONDARY_BUTTON, &"download")
	import_button.tooltip_text = "APP_BATTLE_MUSIC_IMPORT_TIP"
	import_button.pressed.connect(func() -> void: _pick_file(kind))
	actions.add_child(import_button)
	box.add_child(actions)
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_stretch_ratio = 1.0
	var inner: MarginContainer = TUi.margin(TTokens.SPACE_M)
	card.add_child(inner)
	inner.add_child(box)
	return card


func _track_row(kind: String, track: String, used: int) -> Control:
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var missing: bool = TBattleMusicFiles.file_of(project_dir, track).is_empty()
	var is_playing: bool = playing == kind + ":" + track
	var play: Button = TUi.button("", TTokens.SECONDARY_BUTTON, &"close" if is_playing else &"play")
	play.tooltip_text = "APP_BATTLE_MUSIC_STOP" if is_playing else "APP_BATTLE_MUSIC_PLAY"
	play.disabled = missing
	play.pressed.connect(func() -> void: toggle_play(kind, track))
	row.add_child(play)
	var text: VBoxContainer = TUi.vbox(0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = TUi.label(TBattleMusicFiles.label(track), TTokens.BODY_STRONG)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.clip_text = true
	text.add_child(title)
	var origin: String = tr("APP_BATTLE_MUSIC_FROM_PROJECT") if TBattleMusicFiles.is_project(track) else tr("APP_BATTLE_MUSIC_FROM_TESSERA")
	if missing:
		origin = tr("APP_BATTLE_MUSIC_MISSING")
	var caption: Label = TUi.label("%s · %s" % [origin, tr("APP_BATTLE_MUSIC_USED").format({"count": used})], TTokens.CAPTION)
	caption.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	text.add_child(caption)
	row.add_child(text)
	var remove: Button = TUi.button("", TTokens.SECONDARY_BUTTON, &"trash")
	remove.tooltip_text = "APP_BATTLE_MUSIC_REMOVE"
	remove.pressed.connect(func() -> void: remove_track.call_deferred(kind, track))
	row.add_child(remove)
	return row


func _shown(track: String) -> String:
	return "%s (%s)" % [TBattleMusicFiles.label(track), tr("APP_BATTLE_MUSIC_FROM_TESSERA")] if not TBattleMusicFiles.is_project(track) else track.trim_prefix("res://")


func _pick_file(kind: String) -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.ogg, *.mp3, *.wav ; Audio"])
	picker.title = tr("APP_BATTLE_MUSIC_IMPORT")
	picker.file_selected.connect(func(file: String) -> void: import_file(kind, file))
	picker.visibility_changed.connect(func() -> void:
		if not picker.visible:
			picker.queue_free())
	add_child(picker)
	picker.popup_centered_ratio(0.6)
