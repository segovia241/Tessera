extends SceneTree
## Shows the followers on Petalburg City and saves PNGs (needs a display):
## godot --path . --resolution 1280x720 -s res://tests/ui/scene_lib/capture_followers.gd -- <output folder>
## `followers_walk.png` (three party Pokémon walking behind the player), `followers_companion.png`
## (a companion first in the line), `followers_turn.png` (the line folding after a turn),
## `followers_options.png` (the options row) and `followers_debug.png` (the debug entry). Options and
## saves go to a scratch folder.

const PETALBURG: String = "res://tests/fixtures/pokebw2_maps/maps/petalburg_city.tscn"
const ALLY_SHEET: String = "res://templates/pokebw2/assets/bw2/characters/bianca.png"

var out: String = ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scratch: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/followers")
	out = args[0] if not args.is_empty() else scratch.path_join("shots")
	DirAccess.make_dir_recursive_absolute(out)
	TLocale.user_path = scratch.path_join("capture_locale.cfg")
	TSettings.user_path = scratch.path_join("capture_settings.cfg")
	TSave.directory = scratch.path_join("capture_saves")
	DirAccess.remove_absolute(TSettings.user_path)
	TLocale.set_locale("en")
	TGameBoot.ensure()
	TInputBindings.shared()
	TSave.new_game()
	var party: TParty = TParty.current()
	party.clear()
	for entry: Array in [["Pikachu", false, "M"], ["Eevee", true, "F"], ["Garchomp", false, "F"]]:
		var pokemon: TPokemon = TPokemon.create(entry[0], 30)
		pokemon.shiny = entry[1]
		pokemon.gender = entry[2]
		pokemon.hp = pokemon.max_hp()
		party.add(pokemon)
	TBw2Followers.set_count(3)
	change_scene_to_file(PETALBURG)
	await _frames(10)
	var map: TesseraMap = current_scene as TesseraMap
	var player: TesseraPlayer = map.get_players()[0]
	map.world.place_actor(player.actor, Vector2i(12, 12), TDir.LEFT)
	TFollowers.of(map).place_all()
	await _walk(TPad.DPAD_LEFT, 64)
	await _shot("followers_walk")
	await _walk(TPad.DPAD_DOWN, 40)
	await _shot("followers_turn")
	var ally: TesseraActor = TesseraActor.new()
	ally.name = "Ally"
	ally.sheet = load(ALLY_SHEET) as Texture2D
	player.get_parent().add_child(ally)
	ally.global_position = map.to_global(ally.position_for_pixel((player.actor.cell + Vector2i(0, -1)) * map.get_tile_size()))
	map.register_actor_node(ally)
	TFollowers.of(map).pair_set(ally, true)
	await _walk(TPad.DPAD_RIGHT, 80)
	await _shot("followers_companion")
	var options: TOptionsScreen = TGameScreens.open(self, TOptionsScreen.SCREEN_ID) as TOptionsScreen
	await _frames(4)
	options.select_item(options.row_of(TBw2Followers.COUNT))
	await _shot("followers_options")
	TGameScreens.close_all()
	await _frames(4)
	var debug: TDebugScreen = TDebugMenu.open(self) as TDebugScreen
	await _frames(4)
	debug.select_item(debug.row_of(TBw2Debug.FOLLOWERS))
	await _shot("followers_debug")
	TGameScreens.close_all()
	DirAccess.remove_absolute(TSettings.user_path)
	quit()


func _walk(button: int, frames: int) -> void:
	Input.action_press(TPad.action(button))
	for i: int in frames:
		await physics_frame
	Input.action_release(TPad.action(button))
	await _frames(20)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(shot_name: String) -> void:
	await _frames(12)
	RenderingServer.force_draw()
	root.get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
