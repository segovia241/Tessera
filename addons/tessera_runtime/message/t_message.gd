class_name TMessage
extends RefCounted
## The message box from code. Static, no autoload.
## `await TMessage.show(tree, text)` prints a text and returns when the player closes it;
## `await TMessage.ask(tree, text)` asks Yes or No; `await TMessage.choose(tree, text, options)`
## asks with a list. `open` and `box` give the screen itself to drive it frame by frame, as the
## event scripts do. The look is a `TMessageStyle`: `set_style` (a module's or a game's), the
## project setting `tessera/message/style` (a .tres path) above it, and named ones for single
## messages (`register_style`).
## A text that is a translation key is translated; {PLAYER}, {STR_VAR_1}... and the placeholders
## registered with `register_placeholder` are filled in.

const SCREEN: StringName = &"message"
const SCENE: String = "res://addons/tessera_runtime/message/message_screen.tscn"
const DEFAULT_STYLE: String = "res://addons/tessera_runtime/message/default_style.tres"
const STYLE_SETTING: String = "tessera/message/style"
const PLAYER: String = "PLAYER"
const TEXT_PREFIX: String = "TEXT_"

## The player's name for {PLAYER}. Empty uses the translated default.
static var player_name: String = ""

static var _style: TMessageStyle = null
static var _builtin: TMessageStyle = null
static var _styles: Dictionary[StringName, TMessageStyle] = {}
static var _placeholders: Dictionary[String, Callable] = {}
static var _text_vars: Dictionary[String, String] = {}
static var _placeholder_pattern: RegEx = null
static var _key_pattern: RegEx = null


## The style new message boxes use.
static func style() -> TMessageStyle:
	var override: String = str(ProjectSettings.get_setting(STYLE_SETTING, ""))
	if not override.is_empty() and ResourceLoader.exists(override):
		var custom: TMessageStyle = load(override) as TMessageStyle
		if custom != null:
			return custom
	if _style != null:
		return _style
	if _builtin == null:
		_builtin = load(DEFAULT_STYLE) as TMessageStyle
		if _builtin == null:
			_builtin = TMessageStyle.new()
	return _builtin


## Sets the default style (a module's own). Null goes back to the built-in one.
static func set_style(new_style: TMessageStyle) -> void:
	_style = new_style


static func register_style(style_name: StringName, named: TMessageStyle) -> void:
	_styles[style_name] = named


static func unregister_style(style_name: StringName) -> void:
	_styles.erase(style_name)


## A style registered by name, or null.
static func named_style(style_name: StringName) -> TMessageStyle:
	return _styles.get(style_name)


## `provider` returns the text that replaces {NAME} in messages.
static func register_placeholder(placeholder: String, provider: Callable) -> void:
	_placeholders[placeholder] = provider


static func unregister_placeholder(placeholder: String) -> void:
	_placeholders.erase(placeholder)


## Sets a text buffer: {NAME} in later messages shows `value` (STR_VAR_1...).
static func set_text_var(var_name: String, value: String) -> void:
	_text_vars[var_name] = value


static func text_var(var_name: String) -> String:
	return _text_vars.get(var_name, "")


static func clear_text_vars() -> void:
	_text_vars.clear()


## The text a message shows: translated when it is a translation key, placeholders filled in.
static func format(text: String) -> String:
	var out: String = translate(text)
	if not out.contains("{"):
		return out
	if _placeholder_pattern == null:
		_placeholder_pattern = RegEx.create_from_string("\\{([A-Z0-9_]+)\\}")
	var result: String = ""
	var last: int = 0
	for found: RegExMatch in _placeholder_pattern.search_all(out):
		result += out.substr(last, found.get_start() - last)
		result += _placeholder(found.get_string(1), found.get_string())
		last = found.get_end()
	return result + out.substr(last)


## `text` translated when the whole of it is a translation key; otherwise as it is.
static func translate(text: String) -> String:
	if _key_pattern == null:
		_key_pattern = RegEx.create_from_string("^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$")
	if text.length() > 96 or _key_pattern.search(text) == null:
		return text
	return str(TranslationServer.translate(StringName(text)))


## The open message box, or null.
static func box() -> TMessageScreen:
	for screen: TGameScreen in TGameScreens.stack():
		var message: TMessageScreen = screen as TMessageScreen
		if message != null and not message.is_closing:
			return message
	return null


static func is_open() -> bool:
	return box() != null


## Opens the message box with `text`, or gives the open one the new text. Options: `hold` (stay
## open when the text ends), `style` (a `TMessageStyle` or the name of a registered one), `speed`.
static func open(tree: SceneTree, text: String, options: Dictionary = {}) -> TMessageScreen:
	TGameBoot.ensure()
	var wanted: TMessageStyle = _style_option(options.get("style"))
	var keep_open: bool = bool(options.get("hold", false))
	var current: TMessageScreen = box()
	if current != null:
		current.apply_style(wanted if wanted != null else style())
		if options.has("speed"):
			current.speed_override = int(options["speed"])
		current.say(text, keep_open)
		return current
	var screen_args: Dictionary = {"text": text, "hold": keep_open}
	if wanted != null:
		screen_args["style"] = wanted
	if options.has("speed"):
		screen_args["speed"] = int(options["speed"])
	return TGameScreens.open(tree, SCREEN, screen_args) as TMessageScreen


static func close() -> void:
	var current: TMessageScreen = box()
	if current != null:
		current.close()


## Prints `text` and returns when the player closes the box (with `hold`: when it is printed, and
## the box stays open).
static func show(tree: SceneTree, text: String, options: Dictionary = {}) -> void:
	var screen: TMessageScreen = open(tree, text, options)
	if screen == null:
		return
	if screen.hold:
		await screen.printed
	else:
		await screen.closed


## Prints `text` and asks Yes or No. Cancel answers No.
static func ask(tree: SceneTree, text: String, default_yes: bool = true, options: Dictionary = {}) -> bool:
	var answers: PackedStringArray = PackedStringArray(["MESSAGE_YES", "MESSAGE_NO"])
	return await choose(tree, text, answers, 0 if default_yes else 1, 1, options) == 0


## Prints `text` and asks with a list. Returns the index picked, or `cancel_value` on cancel (a
## negative `cancel_value` makes cancel do nothing).
static func choose(tree: SceneTree, text: String, choices: PackedStringArray, default_index: int = 0,
		cancel_value: int = -1, options: Dictionary = {}) -> int:
	var screen: TMessageScreen = box()
	if screen == null or not text.is_empty():
		var held: Dictionary = options.duplicate()
		held["hold"] = true
		screen = open(tree, text, held)
		if screen == null:
			return cancel_value
	if not screen.is_printed():
		await screen.printed
	screen.ask(choices, default_index, cancel_value)
	var picked: int = await screen.chosen
	if not bool(options.get("hold", false)):
		screen.close()
	return picked


static func _style_option(value: Variant) -> TMessageStyle:
	if value is TMessageStyle:
		return value as TMessageStyle
	if value is String or value is StringName:
		return named_style(StringName(str(value)))
	return null


static func _placeholder(placeholder: String, original: String) -> String:
	if _placeholders.has(placeholder):
		return str(_placeholders[placeholder].call())
	if _text_vars.has(placeholder):
		return _text_vars[placeholder]
	if placeholder == PLAYER:
		return player_name if not player_name.is_empty() else str(TranslationServer.translate(&"MESSAGE_PLAYER_NAME"))
	if placeholder.begins_with("STR_VAR_"):
		return ""
	if placeholder.begins_with(TEXT_PREFIX):
		return TSave.state().get_text(StringName(placeholder))
	return original
