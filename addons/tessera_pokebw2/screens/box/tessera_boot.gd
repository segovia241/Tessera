extends RefCounted
## Registers the storage screen (`box`), its Y action (`box_mode`) and the special
## `ShowPokemonStorageSystemPC` (the PC of the Pokémon Centers) that opens it and waits for it.

const SCREEN_SCENE: String = "res://addons/tessera_pokebw2/screens/box/box_screen.tscn"


static func boot() -> void:
	TPokemonBoxes.shared()
	TGameScreens.register(TBoxScreen.SCREEN_ID, SCREEN_SCENE)
	if TGameInput.default_buttons(TBoxScreen.MODE_ACTION).is_empty():
		TGameInput.register(TBoxScreen.MODE_ACTION, PackedInt32Array([TPad.Y]))
	TScript.register_special("ShowPokemonStorageSystemPC", open_storage)


static func open_storage(ctx: TScriptContext) -> Variant:
	var tree: SceneTree = ctx.map.get_tree() if ctx != null and ctx.map != null else Engine.get_main_loop() as SceneTree
	var screen: TGameScreen = TGameScreens.open(tree, TBoxScreen.SCREEN_ID)
	if screen == null:
		return null
	var done: Array[bool] = [false]
	screen.closed.connect(func(_result: Variant) -> void: done[0] = true)
	return func() -> bool: return done[0]
