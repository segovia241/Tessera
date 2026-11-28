extends SceneTree
## godot --fixed-fps 60 --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_shop.gd -- <output folder>

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"

var _out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else OS.get_environment("HOME").path_join(".cache/tessera_tests/shop_shots")
	DirAccess.make_dir_recursive_absolute(_out)
	TGameBoot.ensure()
	TSave.new_game()
	change_scene_to_file(MAP)
	for i: int in 30:
		await process_frame
	TGameScreens.close_all()
	TBag.current().set_money(4850)
	TBag.current().add(&"potion", 3)
	for n: int in 3:
		TGameFlags.set_value(TBw2Flags.badge_flag(n + 1), true)
	var stock: Array[StringName] = TBw2Shop.stock_of(null, "BADGE")
	_clerk(stock)
	for i: int in 600:
		await process_frame
		if TMessage.box() != null and not TMessage.box()._choices.is_empty():
			break
	for i: int in 20:
		await process_frame
	_shot("1_welcome")
	_press()
	var shop: TBw2ShopScreen = null
	for i: int in 300:
		await process_frame
		shop = TGameScreens.top() as TBw2ShopScreen
		if shop != null:
			break
	shop.move(2)
	for i: int in 10:
		await process_frame
	_shot("2_list")
	shop.buy(shop.stock[shop.cursor])
	for i: int in 90:
		await process_frame
	var quantity: TBw2QuantityScreen = TGameScreens.top() as TBw2QuantityScreen
	if quantity != null:
		quantity.change(4)
	for i: int in 10:
		await process_frame
	_shot("3_quantity")
	quit()


func _clerk(stock: Array[StringName]) -> void:
	await TBw2Shop.run(self, stock)


func _press() -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = TPad.action(TPad.A)
	press.pressed = true
	Input.parse_input_event(press)
	var release: InputEventAction = InputEventAction.new()
	release.action = TPad.action(TPad.A)
	release.pressed = false
	Input.parse_input_event(release)


func _shot(shot_name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
