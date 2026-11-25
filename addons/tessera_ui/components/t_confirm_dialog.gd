class_name TConfirmDialog
extends TDialog
## Yes/no question built on [TDialog]. Use [method ask] for the common case; set [member danger]
## for destructive actions so the confirm button turns red.

signal confirmed
signal cancelled

## Explanation shown under the title.
@export var message: String = "": set = set_message
## Label of the confirm button.
@export var confirm_text: String = "UI_CONFIRM": set = set_confirm_text
## Label of the cancel button.
@export var cancel_text: String = "UI_CANCEL": set = set_cancel_text
## Styles the confirm button as destructive.
@export var danger: bool = false: set = set_danger

var confirm_button: Button
var cancel_button: Button
var _message_label: Label
var _answered: bool = false


func _init() -> void:
	super()
	max_width = 440
	_message_label = TUi.wrapped_label("", TTokens.SECONDARY_TEXT)
	content.add_child(_message_label)
	cancel_button = add_action(cancel_text, TTokens.FLAT_BUTTON)
	cancel_button.pressed.connect(_answer.bind(false))
	confirm_button = add_action(confirm_text, TTokens.PRIMARY_BUTTON)
	confirm_button.pressed.connect(_answer.bind(true))
	closed.connect(func() -> void:
		if not _answered:
			_answered = true
			cancelled.emit())


static func ask(from: Node, p_title: String, p_message: String, p_confirm: String = "UI_CONFIRM",
		p_danger: bool = false) -> TConfirmDialog:
	var d: TConfirmDialog = TConfirmDialog.new()
	d.title = p_title
	d.message = p_message
	d.confirm_text = p_confirm
	d.danger = p_danger
	d.open(from)
	return d


func set_message(value: String) -> void:
	message = value
	_message_label.text = value


func set_confirm_text(value: String) -> void:
	confirm_text = value
	if confirm_button != null:
		confirm_button.text = value


func set_cancel_text(value: String) -> void:
	cancel_text = value
	if cancel_button != null:
		cancel_button.text = value


func set_danger(value: bool) -> void:
	danger = value
	confirm_button.theme_type_variation = TTokens.DANGER_BUTTON if value else TTokens.PRIMARY_BUTTON


func _answer(yes: bool) -> void:
	if _answered:
		return
	_answered = true
	if yes:
		confirmed.emit()
	else:
		cancelled.emit()
	close()
