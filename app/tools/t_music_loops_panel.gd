class_name TMusicLoopsPanel
extends VBoxContainer
## The Tools module's Music loops tab (`TMusicLoops`): the audio files of the project's work folder
## in a picker (Add file copies one there, Open folder shows it), the chosen one's waveform with its
## loop (from the file's tags when it has them; set with the two fields or clicking the waveform),
## Listen to the join (the last seconds before the loop's end, then on from its start), and Make
## music, which writes the looping music to the project's music folder.

## A music was made: its path in the project.
signal made(path: String)

## Seconds heard before the loop's end when listening to the join.
const JOIN_LEAD: float = 3.0

var project_dir: String = ""
var picker: OptionButton = null
var waveform: TWaveformView = null
var start_field: SpinBox = null
var end_field: SpinBox = null
var player: AudioStreamPlayer = null
## The file shown and its decoded sound (null for none).
var decoded: TMusicLoops.Decoded = null
var _files: PackedStringArray = PackedStringArray()
var _info: Label = null
var _result: Label = null
var _make: Button = null
var _sheet: VBoxContainer = null
var _empty: TEmptyState = null


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_M)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_head_card())
	_empty = TEmptyState.new()
	_empty.icon_name = &"play"
	_empty.title = "APP_LOOPS_EMPTY_TITLE"
	_empty.message = "APP_LOOPS_EMPTY_MESSAGE"
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_empty)
	_sheet = TUi.vbox(TTokens.SPACE_M)
	_sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_sheet)
	_build_sheet()
	player = AudioStreamPlayer.new()
	add_child(player)
	refresh_files()


func _process(_delta: float) -> void:
	if waveform == null:
		return
	if player.playing and decoded != null:
		var wav: AudioStreamWAV = player.stream as AudioStreamWAV
		waveform.set_cursor(player.get_playback_position() if wav != null else -1.0)
	elif waveform.cursor >= 0.0:
		waveform.set_cursor(-1.0)


## Lists the work folder's audio files and shows the first (or the one shown before).
func refresh_files(keep: String = "") -> void:
	TMusicLoops.work_dir(project_dir)
	_files = TMusicLoops.files(project_dir)
	picker.clear()
	for file: String in _files:
		picker.add_item(file)
	var shown: String = keep if _files.has(keep) else (decoded.file if decoded != null and _files.has(decoded.file) else "")
	if shown.is_empty() and not _files.is_empty():
		shown = _files[0]
	_empty.visible = _files.is_empty()
	_sheet.visible = not _files.is_empty()
	if not shown.is_empty():
		picker.select(_files.find(shown))
		show_file(shown)


## Decodes a work file and shows it with its loop.
func show_file(file_name: String) -> void:
	stop()
	decoded = TMusicLoops.decode(project_dir, file_name)
	_result.text = ""
	if decoded == null:
		_info.text = tr("APP_LOOPS_CANNOT_READ")
		_make.disabled = true
		return
	_make.disabled = false
	var loop: Vector2 = TMusicLoops.default_loop(decoded)
	var made_path: String = TMusicLoops.output_of(project_dir, file_name)
	if not made_path.is_empty():
		var record: Dictionary = TMusicLoops.read_record(project_dir)[made_path] as Dictionary
		loop = Vector2(float(record.get("start", loop.x)), float(record.get("end", loop.y)))
		_result.text = tr("APP_LOOPS_ALREADY_MADE").format({"path": made_path})
	waveform.set_sound(decoded.frames, decoded.rate)
	for field: SpinBox in [start_field, end_field]:
		field.max_value = decoded.length
	set_loop(loop.x, loop.y)
	var tags: String = tr("APP_LOOPS_TAGS").format({"start": "%.3f" % decoded.tag_start, "end": "%.3f" % decoded.tag_end}) if decoded.tag_start >= 0.0 else tr("APP_LOOPS_NO_TAGS")
	_info.text = "%s · %s · %s" % [tr("APP_LOOPS_LENGTH").format({"seconds": "%.3f" % decoded.length}),
		("%d Hz" % int(decoded.source_rate)) if decoded.source_rate > 0.0 else file_name.get_extension().to_upper(), tags]


## Sets the loop shown (clamped to the sound).
func set_loop(start: float, end: float) -> void:
	if decoded == null:
		return
	var loop_end: float = clampf(end, 0.02, decoded.length)
	var loop_start: float = clampf(start, 0.0, loop_end - 0.01)
	start_field.set_value_no_signal(loop_start)
	end_field.set_value_no_signal(loop_end)
	waveform.set_loop(loop_start, loop_end)
	_make.tooltip_text = "APP_LOOPS_MAKE_KEEP_TIP" if decoded.file.get_extension().to_lower() != "wav" and TMusicLoops.ends_at_file_end(decoded, loop_end) else "APP_LOOPS_MAKE_WAV_TIP"


## Plays the loop shown from `seconds` (it goes on looping); a time before the start plays from there.
func listen_from(seconds: float) -> void:
	if decoded == null:
		return
	player.stream = TMusicLoops.preview(decoded, start_field.value, end_field.value)
	player.play(clampf(seconds, 0.0, end_field.value - 0.01))


## Plays the last seconds before the loop's end, so the join is heard.
func listen_join() -> void:
	listen_from(maxf(start_field.value, end_field.value - JOIN_LEAD))


func stop() -> void:
	if player != null:
		player.stop()


## Makes the looping music of the file shown; returns its path in the project ("" on failure).
func make_music() -> String:
	if decoded == null:
		return ""
	var path: String = TMusicLoops.make(project_dir, decoded, start_field.value, end_field.value)
	_result.text = tr("APP_LOOPS_MADE").format({"path": path}) if not path.is_empty() else tr("APP_LOOPS_MAKE_FAILED")
	if not path.is_empty():
		made.emit(path)
	return path


## Copies an audio file into the work folder and shows it.
func add_file(file: String) -> String:
	var added: String = TMusicLoops.add_file(project_dir, file)
	refresh_files(added)
	return added


func _head_card() -> Control:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	var title: Label = TUi.label("APP_LOOPS_TITLE", TTokens.CARD_TITLE)
	box.add_child(title)
	var hint: Label = TUi.label(tr("APP_LOOPS_HINT").format({"folder": TMusicLoops.WORK_DIR, "out": TMusicLoops.OUT_DIR}), TTokens.CAPTION)
	hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	picker = OptionButton.new()
	picker.name = "LoopFiles"
	picker.fit_to_longest_item = false
	picker.custom_minimum_size = Vector2(320, 0)
	picker.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	picker.item_selected.connect(func(i: int) -> void: show_file(_files[i]))
	row.add_child(picker)
	var add: Button = TUi.button("APP_LOOPS_ADD_FILE", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(_pick_file)
	row.add_child(add)
	var open: Button = TUi.button("APP_LOOPS_OPEN_FOLDER", TTokens.SECONDARY_BUTTON, &"folder")
	open.pressed.connect(func() -> void: OS.shell_open(TMusicLoops.work_dir(project_dir)))
	row.add_child(open)
	var reload: Button = TUi.button("APP_LOOPS_REFRESH", TTokens.SECONDARY_BUTTON, &"reset")
	reload.pressed.connect(func() -> void: refresh_files())
	row.add_child(reload)
	box.add_child(row)
	return _card(box)


func _build_sheet() -> void:
	var box: VBoxContainer = TUi.vbox(TTokens.SPACE_S)
	_info = TUi.label("", TTokens.CAPTION)
	_info.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_info)
	waveform = TWaveformView.new()
	waveform.name = "Waveform"
	waveform.tooltip_text = "APP_LOOPS_WAVE_TIP"
	waveform.marker_moved.connect(func(which: String, seconds: float) -> void:
		if which == "start":
			set_loop(seconds, end_field.value)
		else:
			set_loop(start_field.value, seconds))
	box.add_child(waveform)
	var fields: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
	start_field = _seconds_field("APP_LOOPS_START", fields)
	start_field.value_changed.connect(func(v: float) -> void: set_loop(v, end_field.value))
	end_field = _seconds_field("APP_LOOPS_END", fields)
	end_field.value_changed.connect(func(v: float) -> void: set_loop(start_field.value, v))
	box.add_child(fields)
	var actions: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var join: Button = TUi.button("APP_LOOPS_LISTEN_JOIN", TTokens.SECONDARY_BUTTON, &"play")
	join.tooltip_text = "APP_LOOPS_LISTEN_JOIN_TIP"
	join.pressed.connect(listen_join)
	actions.add_child(join)
	var whole: Button = TUi.button("APP_LOOPS_LISTEN_START", TTokens.SECONDARY_BUTTON, &"play")
	whole.pressed.connect(func() -> void: listen_from(0.0))
	actions.add_child(whole)
	var halt: Button = TUi.button("APP_LOOPS_STOP", TTokens.SECONDARY_BUTTON, &"close")
	halt.pressed.connect(stop)
	actions.add_child(halt)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	_make = TUi.button("APP_LOOPS_MAKE", TTokens.PRIMARY_BUTTON, &"check")
	_make.name = "MakeMusic"
	_make.pressed.connect(func() -> void: make_music())
	actions.add_child(_make)
	box.add_child(actions)
	_result = TUi.label("", TTokens.CAPTION)
	_result.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_result)
	_sheet.add_child(_card(box))


func _seconds_field(key: String, row: HBoxContainer) -> SpinBox:
	row.add_child(TUi.label(key, TTokens.FIELD_LABEL))
	var field: SpinBox = SpinBox.new()
	field.step = 0.001
	field.suffix = "s"
	field.custom_minimum_size = Vector2(160, 0)
	row.add_child(field)
	return field


func _pick_file() -> void:
	var dialog: FileDialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = PackedStringArray(["*.ogg, *.mp3, *.wav ; Audio"])
	dialog.title = tr("APP_LOOPS_ADD_FILE")
	dialog.file_selected.connect(func(file: String) -> void: add_file(file))
	dialog.visibility_changed.connect(func() -> void:
		if not dialog.visible:
			dialog.queue_free())
	add_child(dialog)
	dialog.popup_centered_ratio(0.6)


func _card(content: Control) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = TTokens.CARD_FLUSH
	var inner: MarginContainer = TUi.margin(TTokens.SPACE_M)
	card.add_child(inner)
	inner.add_child(content)
	return card
