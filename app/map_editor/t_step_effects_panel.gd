class_name TStepEffectsPanel
extends VBoxContainer
## The map editor's Effects tab: the project's step effects (`TStepEffects`, the file
## `data/step_effects.json`), one compact card each: the effect playing, the behavior that plays it,
## its frames and seconds per frame, in front of the character or behind, kept while standing.
## "Add effect" takes a sprite sheet (copied into the project, frames guessed). Every change is
## written at once.

const SHEETS_DIR: String = "res://assets/step_effects"
const PREVIEW: Vector2 = Vector2(56, 56)
const SPIN_WIDTH: float = 72.0

var project_dir: String = ""
var effects: Array[TStepEffects.Effect] = []
var _list: VBoxContainer = null


func _init(p_project_dir: String = "") -> void:
	project_dir = p_project_dir
	add_theme_constant_override("separation", TTokens.SPACE_S)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	TGameBoot.ensure()
	effects = TStepEffects.read(file_path())
	var add: Button = TUi.button("APP_EDITOR_EFFECT_ADD", TTokens.SECONDARY_BUTTON, &"plus")
	add.pressed.connect(_pick_sheet)
	add_child(add)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	_list = TUi.vbox(TTokens.SPACE_S)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	rebuild()


func file_path() -> String:
	return TGodotText.project_file(project_dir, TStepEffects.file)


func rebuild() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	if effects.is_empty():
		_list.add_child(TUi.wrapped_label("APP_EDITOR_EFFECTS_EMPTY", TTokens.SECONDARY_TEXT))
	for i: int in effects.size():
		_list.add_child(_card(i))


func _card(index: int) -> Control:
	var effect: TStepEffects.Effect = effects[index]
	var card: TCard = TCard.new()
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	card.add_child(row)
	var preview: TAnimationPreview = TAnimationPreview.new()
	preview.custom_minimum_size = PREVIEW
	var image: Image = Image.load_from_file(TGodotText.project_file(project_dir, effect.sheet))
	if image != null and not image.is_empty():
		preview.texture = ImageTexture.create_from_image(image)
	preview.frame_size = effect.frame_size
	preview.frames = effect.frames
	preview.seconds = effect.seconds
	preview.tooltip_text = effect.sheet
	row.add_child(preview)
	var fields: VBoxContainer = TUi.vbox(TTokens.SPACE_XS)
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fields)
	var top: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var behavior: OptionButton = OptionButton.new()
	behavior.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	behavior.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	behavior.custom_minimum_size = Vector2(SPIN_WIDTH, 0)
	behavior.clip_text = true
	behavior.tooltip_text = "APP_EDITOR_EFFECT_BEHAVIOR"
	var names: PackedStringArray = behavior_names()
	for behavior_name: String in names:
		behavior.add_item(behavior_name)
	behavior.select(maxi(0, names.find(effect.behavior)))
	behavior.item_selected.connect(func(i: int) -> void:
		effect.behavior = names[i]
		save())
	top.add_child(behavior)
	var remove: TIconButton = TIconButton.new()
	remove.icon_name = &"trash"
	remove.tooltip_text = "APP_EDITOR_EFFECT_REMOVE"
	remove.pressed.connect(func() -> void:
		effects.remove_at(index)
		save()
		rebuild())
	top.add_child(remove)
	fields.add_child(top)
	var numbers: HBoxContainer = TUi.hbox(TTokens.SPACE_XS)
	var frames: SpinBox = _spin(1, 64, 1, effect.frames, "APP_EDITOR_ANIM_FRAMES")
	frames.value_changed.connect(func(v: float) -> void:
		effect.frames = int(v)
		preview.frames = effect.frames
		save())
	numbers.add_child(frames)
	var seconds: SpinBox = _spin(0.02, 2.0, 0.01, effect.seconds, "APP_EDITOR_ANIM_SECONDS")
	seconds.suffix = "s"
	seconds.value_changed.connect(func(v: float) -> void:
		effect.seconds = v
		preview.seconds = v
		save())
	numbers.add_child(seconds)
	fields.add_child(numbers)
	var flags: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	var front: CheckBox = CheckBox.new()
	front.text = "APP_EDITOR_EFFECT_FRONT"
	front.tooltip_text = "APP_EDITOR_EFFECT_FRONT_TIP"
	front.button_pressed = effect.front
	front.toggled.connect(func(on: bool) -> void:
		effect.front = on
		save())
	flags.add_child(front)
	var hold: CheckBox = CheckBox.new()
	hold.text = "APP_EDITOR_EFFECT_HOLD"
	hold.tooltip_text = "APP_EDITOR_EFFECT_HOLD_TIP"
	hold.button_pressed = effect.hold
	hold.toggled.connect(func(on: bool) -> void:
		effect.hold = on
		save())
	flags.add_child(hold)
	fields.add_child(flags)
	return card


func _spin(low: float, high: float, step: float, value: float, tip: String) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = step
	spin.value = value
	spin.tooltip_text = tip
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spin.custom_minimum_size = Vector2(SPIN_WIDTH, 0)
	spin.get_line_edit().custom_minimum_size = Vector2.ZERO
	spin.get_line_edit().expand_to_text_length = false
	return spin


## Every registered behavior's name but "normal", in id order.
static func behavior_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for id: int in TBehavior.ids():
		if id != TBehavior.NORMAL:
			out.append(TBehavior.name_of(id))
	return out


## Writes the effects file. Returns an error.
func save() -> Error:
	return TStepEffects.write(file_path(), effects)


## Adds an effect from a sprite sheet: copied into the project, its frames guessed, for the first
## behavior that has none yet.
func add_from_sheet(file: String) -> TStepEffects.Effect:
	var image: Image = Image.load_from_file(file)
	if image == null or image.is_empty():
		return null
	var base: String = file.get_file().get_basename().to_snake_case().validate_filename()
	var target: String = SHEETS_DIR.path_join(base + ".png")
	var n: int = 2
	while FileAccess.file_exists(TGodotText.project_file(project_dir, target)):
		target = SHEETS_DIR.path_join("%s_%d.png" % [base, n])
		n += 1
	DirAccess.make_dir_recursive_absolute(TGodotText.project_file(project_dir, target).get_base_dir())
	image.save_png(TGodotText.project_file(project_dir, target))
	var guess: Array = TEditorTileSet.guess_frames(image)
	var effect: TStepEffects.Effect = TStepEffects.Effect.new()
	effect.sheet = target
	effect.frame_size = guess[0]
	effect.frames = guess[1]
	var used: PackedStringArray = PackedStringArray()
	for existing: TStepEffects.Effect in effects:
		used.append(existing.behavior)
	for behavior_name: String in behavior_names():
		if not used.has(behavior_name):
			effect.behavior = behavior_name
			break
	if effect.behavior.is_empty():
		effect.behavior = behavior_names()[0]
	effects.append(effect)
	save()
	rebuild()
	return effect


func _pick_sheet() -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
	picker.filters = PackedStringArray(["*.png, *.webp ; Images"])
	picker.title = tr("APP_EDITOR_EFFECT_ADD")
	picker.file_selected.connect(func(file: String) -> void: add_from_sheet(file))
	picker.visibility_changed.connect(func() -> void:
		if not picker.visible:
			picker.queue_free())
	add_child(picker)
	picker.popup_centered_ratio(0.6)
