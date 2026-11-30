class_name TBw2LinkBattle
extends RefCounted
## One battle against another player of the multiplayer session, on the battle screen, played
## through the network client `TBattleNet` gives (`TBattleNetClient`): the host runs the simulator,
## each game shows its own side. As B2W2's link battles (the Union Room, the Battle Club), the party
## is not changed by it: no experience, no money, HP and PP as they were. The field's music comes
## back and the map ticks again when it ends.
##
## It opens as a trainer battle does (`TBw2WildBattle.trainers_appear`, `trainers_leave`, B2W2's
## `BtlvScu_StepOneTrainerAppear`): the other player shows in front with its own sprite (Nate's, or
## Rosa's for a girl: `foe_girl`, `TBw2TrainerClasses.player_front_sprite`), "You are challenged by
## X!", and goes as its Pokémon is sent out; then this game's player, seen from behind
## (`player_back_sprite`), throws its first Pokémon while its ball gauge slides in. The other side
## comes first on both games (`foes_first`), whichever is the simulator's p1.

signal finished(winner: String)

## The battle music (B2W2's trainer battle) and the backdrop.
const MUSIC: String = "res://addons/tessera_pokebw2/field/music/vs_trainer.ogg"
const ENVIRONMENT: String = "grass"

static var active: TBw2LinkBattle = null

var map: TesseraMap = null
var client: TBattleNetClient = null
var screen: TBw2BattleScreen = null
var scene: TBattleScene = null
var winner: String = ""
## The other player's name and whether it plays a girl.
var foe_name: String = ""
var foe_girl: bool = false
var _tree: SceneTree = null
var _map_ticked: bool = true
var _music_before: AudioStream = null


static func is_running() -> bool:
	return active != null


## Starts the battle of `battle_client` over `on_map` against `p_foe_name` (`girl`: plays Rosa);
## null when another battle is on.
static func start(on_map: TesseraMap, battle_client: TBattleNetClient, p_foe_name: String = "", girl: bool = false) -> TBw2LinkBattle:
	if is_running() or TBw2WildBattle.is_running() or battle_client == null:
		return null
	var battle: TBw2LinkBattle = TBw2LinkBattle.new()
	battle.map = on_map
	battle.client = battle_client
	battle.foe_name = p_foe_name
	battle.foe_girl = girl
	active = battle
	battle.run.call_deferred()
	return battle


func run() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_music_before = TMapMusic.current()
	if map != null and is_instance_valid(map):
		_map_ticked = map.auto_tick
		map.auto_tick = false
	var music: AudioStream = load(MUSIC) as AudioStream if ResourceLoader.exists(MUSIC) else null
	if music != null:
		var ogg: AudioStreamOggVorbis = music as AudioStreamOggVorbis
		if ogg != null:
			ogg.loop = true
		TMapMusic.play(_tree, music)
	screen = TGameScreens.open(_tree, TBw2WildBattle.SCREEN_ID, {"environment": ENVIRONMENT, "terrain": "", "period": ""}) as TBw2BattleScreen
	if screen == null or screen.battle_scene == null:
		push_warning("TBw2LinkBattle: the screen '%s' is not a TBw2BattleScreen" % TBw2WildBattle.SCREEN_ID)
		_end()
		return
	scene = screen.battle_scene
	screen.fade.color = Color.BLACK
	scene.allow_bag = false
	scene.allow_run = false
	scene.finished.connect(func(won: String) -> void: winner = won, CONNECT_ONE_SHOT)
	_prepare_intros()
	scene.bind(client)
	await screen.fade_to(0.0)
	if not scene.ended:
		await scene.finished
	await screen.fade_to(1.0)
	screen.close()
	_end()


func _prepare_intros() -> void:
	var presenter: TBattlePresenter = scene.presenter
	presenter.foes_first = true
	presenter.foe_intro = _foe_intro
	presenter.foe_leave = func() -> void: TBw2WildBattle.trainers_leave(scene)
	presenter.own_intro = _own_intro
	presenter.ball_states = func(own: bool) -> Array[int]:
		return TBw2WildBattle.gauge_states(TParty.current().members) if own else [] as Array[int]


## The other player appears in front and challenges.
func _foe_intro() -> void:
	var trainers: Array[TBattleTrainerSprite] = []
	var layout: TBattleLayout = scene.layout
	if layout != null and layout.foe_trainer != null and layout.foe_trainer.setup(TBw2TrainerClasses.player_front_sprite(foe_girl)):
		trainers.append(layout.foe_trainer)
	await TBw2WildBattle.trainers_appear(scene, trainers, func() -> void:
		await scene.presenter.say(str(TranslationServer.translate(&"BW2_BATTLE_CHALLENGED")).format({"trainer": foe_name})))


## This game's player, seen from behind, to throw its first Pokémon.
func _own_intro() -> bool:
	var layout: TBattleLayout = scene.layout if scene != null else null
	var trainer: TBattleTrainerSprite = layout.near_trainer if layout != null else null
	if trainer == null or not trainer.setup(TBw2TrainerClasses.player_back_sprite()):
		return false
	trainer.speed = scene.presenter.speed
	trainer.scale = trainer.base_scale
	trainer.modulate = Color.WHITE
	trainer.visible = true
	trainer.play(0)
	return true


func _end() -> void:
	screen = null
	scene = null
	if map != null and is_instance_valid(map):
		map.auto_tick = _map_ticked
		if _music_before != null:
			TMapMusic.play(_tree, _music_before)
		else:
			TMapMusic.play_for(map)
	if active == self:
		active = null
	finished.emit(winner)
