extends SceneTree
## Shows the message box, the Yes/No box and a list of choices through `TesseraScreenHost`, with
## the Pokémon module's style and with the runtime's own, and saves one PNG of each (needs a
## display):
## godot --path . --resolution 1280x720 -s res://tests/script/capture_message_box.gd -- <output folder>

const FAST: int = 2


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else OS.get_environment("HOME").path_join(".cache/tessera_tests/script/shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/locale/tessera_locale.cfg")
	TLocale.set_locale("en")
	TSettings.user_path = OS.get_environment("HOME").path_join(".cache/tessera_tests/script/settings.cfg")
	TGameBoot.ensure()
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.36, 0.62, 0.38)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(backdrop)
	TMessage.player_name = "Noa"
	await _shots(out, "emerald")
	TMessage.set_style(null)
	await _shots(out, "default")
	quit()


func _shots(out: String, prefix: String) -> void:
	var screen: TMessageScreen = TMessage.open(self, "Hello, {PLAYER}! This is the message box of the game, printing its text.\\lA third line scrolls in.", {"speed": FAST, "hold": true})
	await _settle(screen)
	await _save(out, prefix + "_text.png")
	screen.press()
	await _settle(screen)
	await _save(out, prefix + "_scrolled.png")
	TMessage.open(self, "{COLOR RED}{SHADOW LIGHT_RED}Red{COLOR DEFAULT}{SHADOW DEFAULT}, {COLOR BLUE}{SHADOW LIGHT_BLUE}blue{COLOR DEFAULT}{SHADOW DEFAULT} and {COLOR GREEN}{SHADOW LIGHT_GREEN}green{COLOR DEFAULT}{SHADOW DEFAULT} words.\\nWould you like to save the game?", {"speed": FAST, "hold": true})
	await _settle(screen)
	screen.ask(PackedStringArray(["MESSAGE_YES", "MESSAGE_NO"]), 0, 1)
	await _save(out, prefix + "_yesno.png")
	TMessage.open(self, "Which starter do you choose?", {"speed": FAST, "hold": true})
	await _settle(screen)
	screen.ask(PackedStringArray(["Snivy", "Tepig", "Oshawott", "None of them"]), 1, 127)
	await _save(out, prefix + "_choices.png")
	screen.close()
	await process_frame


func _settle(screen: TMessageScreen) -> void:
	for i: int in 3:
		await physics_frame
	for i: int in 600:
		await physics_frame
		if screen.text.is_finished() or screen.text.is_prompting():
			break
	for i: int in 4:
		await physics_frame


func _save(out: String, file: String) -> void:
	for i: int in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(file))
	print("saved ", out.path_join(file))
