class_name TBw2WildBattle
extends RefCounted
## A wild battle started from the field: the player's party against `wild` (one Pokémon, or two
## for a double battle). The field side (encounters) calls `start`; when the battle is over the
## party already holds the results and `finished` gives the outcome. One at a time (`active`).
##
## `context` keys: `terrain` (`TERRAIN_*`), `double` (bool), `environment` (a battle background
## id), `table` (the encounter table id), `can_run` (bool, default true), `kind` (the encounter
## kind), `partner` (the paired companion's trainer: B2W2 makes it a double battle with the
## companion as partner; there is no trainer data for its team yet, so it is an ordinary double
## battle). Optional: `music` (an AudioStream instead of `default_music`), `dark_grass`, `fishing`,
## `night` (else the clock and the season), `seed` (the battle seed), `speed` (the presenter's speed),
## `raid` (the wild Pokémon is Dynamaxed for the whole battle, with the long raid HP box),
## `battle_weather` / `battle_terrain` (Showdown ids; else the weather drawn over the map, `field_of`).
## `foe_mechanic` (a trainer's: "mega", "zmove", "dynamax" or "terastallize"): the foe uses it the
## first time it can (`TBw2WildAI.mechanic`).
##
## What `run` does, as Black 2 / White 2's wild battle (`BtlSetup_SetWildNormal`, the battle's
## server and client, `EventBattleLose`):
## 1. Builds the setup from the party as it is now (`TBw2WildSetup`) and runs it on a
##    `TBw2WildEngine` in a `TBattleSession` (worker thread) with the wild AI (`TBw2WildAI`).
## 2. Pauses the map (players are locked by the screen) and opens the screen `battle`
##    (`TBw2BattleScreen`) over the field with the battle scene bound to the player's seat.
## 3. Bag (the bag screen: Poké Balls, medicines) and Run come back here and become the engine's
##    `ball`, `item` and `run` choices; their events (`-bw2*`) are played by this object.
## 4. At the end it writes HP, status, PP, held items, experience, EVs, levels and new moves back
##    to the party, adds a caught Pokémon (nickname, party or box) and, after a loss, blacks out:
##    money lost, the party healed, the player taken to the last heal point (`TBw2HealPoint`).
## 5. Fades back to the field, restores music and map, emits `finished`, clears `active`.

signal finished(outcome: StringName)

## Seconds the experience bar takes to fill a whole level.
## A trainer class's base money when its trainer names none (a Youngster's).
const DEFAULT_MONEY_BASE: int = 4
const EXP_FILL_SECONDS: float = 1.2
const WON: StringName = &"won"
const RAN: StringName = &"ran"
const CAUGHT: StringName = &"caught"
## The most frames the screen stays covered waiting for the wild Pokémon's opening (`_wait_opening_shot`).
const OPENING_WAIT_FRAMES: int = 30
const BLACKED_OUT: StringName = &"blacked_out"
const LOST: StringName = &"lost"
const TERRAIN_GRASS: StringName = &"grass"
const TERRAIN_DARK_GRASS: StringName = &"dark_grass"
const TERRAIN_WATER: StringName = &"water"
const TERRAIN_CAVE: StringName = &"cave"

## Where the stats window of a level gained shows in the battle: against the right edge, on the
## message box, as B2W2's (BG3 tile (21, 37), 10x12).
const LEVEL_WINDOW_AT: Vector2 = Vector2(448.0, 40.0)
## The trainer of a trainer battle (`_trainer_intro`, `_trainer_leave`), timed on the real game from
## the start of the fade in from white: B2W2 shows it from frame 30, when its camera cuts from a low
## view of the ground to it; the flat stage cannot draw that view, so it stands as a black shape from
## the start (hiding it showed an empty platform and then the trainer out of nowhere); its colours
## come back from 48 over 16,
## it starts its appearing animation once the camera is still and its line comes 8 frames later
## (with the time the scene takes to start, the line shows about frame 80 as in the game);
## how long it takes to go and how far it moves.
const TRAINER_UNSHADE_AT: float = 48.0
const TRAINER_UNSHADE_FRAMES: float = 16.0
const TRAINER_LINE_AFTER: float = 8.0
const TRAINER_LEAVE_FRAMES: float = 20.0
const TRAINER_LEAVE_SHIFT: Vector2 = Vector2(-8.0, -8.0)
## A beaten trainer coming back for its defeat line, B2W2's effect 0x270 (`effects/063.s`): standing
## where trainers stand (`TRAINER_SPOT`, view position 9), it is put `TRAINER_BACK_START` world units
## to the right, unseen, then over `TRAINER_BACK_FRAMES` it slides `TRAINER_BACK_SLIDE` units to the
## left and fades in while the camera moves `TRAINER_BACK_CAMERA` units (a foe position's x is
## mirrored: `BtlvMcss_MovePosition`). 0x271 (`064.s`) takes it away for the second of two trainers:
## the camera back to the default framing, the trainer `TRAINER_BACK_SLIDE` units to the right
## fading to `TRAINER_AWAY_ALPHA`, then gone. The message window is hidden while they move (the HP
## boxes stay) and comes back for the defeat line.
const TRAINER_SPOT: Vector3 = Vector3(0xbcd / 4096.0, 0x666 / 4096.0, -9.0)
const TRAINER_BACK_START: float = 5.5
const TRAINER_BACK_SLIDE: float = 2.0
const TRAINER_BACK_CAMERA: float = 1.0
const TRAINER_BACK_FRAMES: int = 16
const TRAINER_AWAY_ALPHA: float = 8.0 / 31.0
## A trainer battle outdoors comes in from the white its encounter effect ended on (measured on the
## real game: 28 frames).
const WHITE_FADE_IN_FRAMES: float = 28.0
const SCREEN_ID: StringName = &"battle"
const BAG_SCREEN: StringName = &"bag"
const PARTY_SCREEN: StringName = &"party"
const SUMMARY_SCREEN: StringName = &"summary"
## The summary screen's pages SUMMARY and CHECK MOVES open on.
const SUMMARY_STATS_PAGE: int = 1
const SUMMARY_MOVES_PAGE: int = 2
const BAG_POCKETS: PackedStringArray = ["items", "medicine", "berries"]
const FINAL_CHOICES: PackedStringArray = ["run", "ball ", "item "]
## The money lost by badge count (`LOST_MONEY_MULTIPLIERS`, btl_calc.c), times 4 and the highest level.
const LOST_MONEY_MULTIPLIERS: PackedInt32Array = [2, 4, 6, 9, 12, 16, 20, 25, 30]
const BADGE_FLAGS: PackedStringArray = ["FLAG_BADGE01_GET", "FLAG_BADGE02_GET", "FLAG_BADGE03_GET", "FLAG_BADGE04_GET",
	"FLAG_BADGE05_GET", "FLAG_BADGE06_GET", "FLAG_BADGE07_GET", "FLAG_BADGE08_GET"]
## Where evening begins, day becomes night and night becomes morning, by season (`LIGHT_CHANGE_HOURS`, rtc.c).
const EVENING_START: PackedInt32Array = [17, 19, 17, 17]
const NIGHT_START: PackedInt32Array = [20, 21, 20, 19]
const MORNING_START: PackedInt32Array = [5, 4, 6, 7]
const BALL_MESSAGES: Array[StringName] = [&"BW2_BATTLE_BALL_BROKE_FREE", &"BW2_BATTLE_BALL_APPEARED_CAUGHT",
	&"BW2_BATTLE_BALL_ALMOST", &"BW2_BATTLE_BALL_SO_CLOSE"]
const CURE_MESSAGES: Dictionary[String, StringName] = {
	"psn": &"BW2_BATTLE_CURED_POISON", "tox": &"BW2_BATTLE_CURED_POISON", "brn": &"BW2_BATTLE_CURED_BURN",
	"par": &"BW2_BATTLE_CURED_PARALYSIS", "frz": &"BW2_BATTLE_CURED_FREEZE", "slp": &"BW2_BATTLE_CURED_SLEEP",
}

static var active: TBw2WildBattle = null
## The wild battle music (`SEQ_BGM_VS_NORAPOKE`) and the victory (`SEQ_BGM_WIN1`), from NoomEngine's
## renders; every wild battle that brings no `music` of its own plays `default_music`.
static var default_music: AudioStream = preload("res://addons/tessera_pokebw2/battle/wild/music/battle_wild.ogg")
static var victory_music: AudioStream = preload("res://addons/tessera_pokebw2/battle/wild/music/win_wild.ogg")
## The fanfare of a level gained (`SEQ_ME_LVUP`), played over the paused music.
static var level_up_fanfare: AudioStream = preload("res://addons/tessera_pokebw2/audio/me/lvup.ogg")
## The fanfare of a catch (`SEQ_ME_POKEGET`). B2W2 plays it in place of the battle music as "Gotcha!"
## starts (`btl_client.c`, `BALL_THROW_SEQ_MSG`: `BtlvEffect_PlayBgmNoPinch(0x518)`) and, once it is
## over, the victory music (`BALL_THROW_SEQ_CAUGHT_MSG`: `SEQ_BGM_WIN1`).
static var capture_fanfare: AudioStream = preload("res://addons/tessera_pokebw2/audio/me/pokeget.ogg")
## The sound of a battle fled (`SEQ_SE_NIGERU`), once "Got away safely!" or "fled using its item" is
## written (`btl_server_flow.c` sends it with the line, `SC_MSG_STD_SE`; `BattleClient_ScMsgStdSE`
## plays it when the line is done). Recorded from the game: the renderer has no PSG noise channel.
static var escape_sound: AudioStream = preload("res://addons/tessera_pokebw2/audio/se/nigeru.ogg")
static var _field_music: AudioStream = null
static var _music_started: bool = false

var map: TesseraMap = null
var player: TesseraActor = null
var wild: Array[TPokemon] = []
var context: Dictionary = {}
## The money a beaten trainer paid.
var prize: int = 0
var outcome: StringName = &""
## The outcome of the last wild battle that ended (scripts read it after `dowildbattle`).
static var last_outcome: StringName = &""
## Set by the script command `battlecanlose`: the next battle may be lost without blacking out (an
## event's battle, as B2W2's first rival battle): the party is healed and the player stays where the
## battle was; the script reads the outcome (`trainerbattle_*` leave VAR_RESULT 0). Wild battles and
## the rest black out to the respawn point.
static var next_can_lose: bool = false
## Whether the simulator ran its warm-up battle on the main thread: its classes set up static data
## when first used, and the first battle of a run, started cold on its thread, stalled on them.
static var _simulator_warm: bool = false

## The pieces of the running battle (null before `run` and after the end).
var screen: TBw2BattleScreen = null
var scene: TBattleScene = null
var session: TBattleSession = null
var engine: TBw2WildEngine = null
var built: TBw2WildSetup = null
var client: TBattleLocalClient = null
## The caught Pokémon once added (null otherwise) and the box it went to (-1: the party).
var caught_pokemon: TPokemon = null
var caught_box: int = -1
## Money lost when blacking out.
var money_lost: int = 0
## The battle background's environment (`environment_of(context)`).
var environment: String = ""
## Every message the battle showed, kept after the screen is gone.
var messages: PackedStringArray = PackedStringArray()
## Called once the battle shows (`func(battle: TBw2WildBattle) -> void`): tests drive the menus.
## Whether party members that grew run their evolution after the battle.
var evolve_after: bool = true
var _levels_before: Dictionary[TPokemon, int] = {}
var on_ready: Callable = Callable()
## A team battle's network client when this game follows the other player (`start_team`).
var link_client: TBattleNetClient = null
## False skips every question and message box after the battle (tests): no nickname unless
## `nickname_answer` is set, and the texts only go to the presenter's `messages`.
var interactive: bool = true
var nickname_answer: String = ""
## The Ball thrown at a beaten raid's foe when the battle is not interactive (tests, `_raid_catch`):
## "" throws none.
var raid_ball_answer: String = ""
## The beaten raid's foe was caught (`_raid_catch`).
var raid_caught: bool = false
## A beaten raid's foe with one of these Showdown species tags is caught for sure, as in Sword and
## Shield's Dynamax Adventures (legendary and mythical Pokémon); the others get one throw with
## B2W2's chance. Empty: one throw for every species.
var raid_sure_catch_tags: PackedStringArray = PackedStringArray(["Restricted Legendary", "Sub-Legendary", "Mythical"])
## Without a player (`interactive` off): the answer to "Keep the Nuzlocke rules?" after a wipe.
var keep_rules_answer: bool = true
var _wipe_kept: bool = false

var _tree: SceneTree = null
var _map_ticked: bool = true
var _music_before: AudioStream = null
var _ended: bool = false
var _victory_played: bool = false
var _fanfare_player: AudioStreamPlayer = null
## The trainer's battle lines already said (`trainer_line_due`).
var _lines_said: Dictionary[String, bool] = {}
## The species of each foe sent out, by side and name ("p2Patrat"), for `foe_defeated`.
var _foe_species: Dictionary[String, String] = {}
var _fainted_reported: Dictionary[TPokemon, bool] = {}


## Runs the simulator's warm-up battle once per run. A loading task (`TGameLoading`): it runs
## behind the loading screen after the title, so the first battle does not stall on it; a battle
## started before (tests, the debug menu on a map opened directly) runs it then.
static func warm_simulator() -> void:
	if _simulator_warm:
		return
	_simulator_warm = true
	TShowdownEngine.warm_up()


## Starts a wild battle; null when one is already running.
static func start(on_map: TesseraMap, by: TesseraActor, opponents: Array[TPokemon], battle_context: Dictionary = {}) -> TBw2WildBattle:
	if is_running():
		return null
	warm_simulator()
	if next_can_lose:
		next_can_lose = false
		battle_context = battle_context.duplicate()
		battle_context["can_lose"] = true
	var battle: TBw2WildBattle = TBw2WildBattle.new()
	for member: TPokemon in TParty.current().members:
		battle._levels_before[member] = member.level
	battle.map = on_map
	battle.player = by
	battle.wild = opponents
	battle.context = battle_context
	active = battle
	battle.run.call_deferred()
	return battle


static func is_running() -> bool:
	return active != null


## The follower's side of a team battle (`TBw2LinkBattles`): the same battle screen as a wild or
## trainer battle against `opponents`, played through the host's `team_client` instead of a local
## session.
static func start_team(on_map: TesseraMap, by: TesseraActor, opponents: Array[TPokemon], battle_context: Dictionary,
		team_client: TBattleNetClient) -> TBw2WildBattle:
	var battle: TBw2WildBattle = start(on_map, by, opponents, battle_context)
	if battle != null:
		battle.link_client = team_client
	return battle


## Starts the battle music at the encounter, before the transition (B2W2 starts it with the
## encounter effect); the battle keeps it and gives the field's back at the end.
static func start_music(tree: SceneTree, music: AudioStream = null) -> void:
	var stream: AudioStream = music if music != null else default_music
	if stream == null or tree == null:
		return
	if not _music_started:
		_field_music = TMapMusic.current()
	_music_started = true
	TMapMusic.play(tree, stream)


## The field's music to give back after the battle when something else plays before it (a
## trainer's eye music, which B2W2 pushes over the field's).
static func keep_field_music(stream: AudioStream) -> void:
	if not _music_started:
		_field_music = stream
		_music_started = true



## The day period the battle background shows: `night` when the context says so (else the clock's
## night), `eve` in the evening, empty by day.
func day_period() -> String:
	var hour: int = int(Time.get_time_dict_from_system()["hour"])
	var season: int = TBw2Season.current()
	var night: bool = bool(context["night"]) if context.has("night") else is_night(season, hour)
	if night:
		return "night"
	return "eve" if is_evening(season, hour) else ""


## Black 2 / White 2's evening for `season` (0 spring) and `hour` (`LIGHT_CHANGE_HOURS`, rtc.c).
static func is_evening(season: int, hour: int) -> bool:
	var s: int = clampi(season, 0, 3)
	return hour >= EVENING_START[s] and hour < NIGHT_START[s]


## Black 2 / White 2's day period: true at night or midnight for `season` (0 spring) and `hour`.
static func is_night(season: int, hour: int) -> bool:
	var s: int = clampi(season, 0, 3)
	return hour >= NIGHT_START[s] or hour < MORNING_START[s]


## `BtlCalc_GetLostMoney`: four times the highest level in the party times the multiplier of the
## badge count; never more than the money carried (`CalcLossMoney`).
static func lost_money(badges: int, highest_level: int, money: int) -> int:
	var index: int = clampi(badges, 0, LOST_MONEY_MULTIPLIERS.size() - 1)
	return mini(maxi(1, highest_level) * 4 * LOST_MONEY_MULTIPLIERS[index], maxi(0, money))


static func badge_count() -> int:
	var count: int = 0
	for flag: String in BADGE_FLAGS:
		if TSave.state().flag(StringName(flag)):
			count += 1
	return count


## The battle environment for a terrain: `context.environment` when set, else the terrain's.
static func environment_of(battle_context: Dictionary) -> String:
	var given: String = String(battle_context.get("environment", ""))
	if not given.is_empty():
		return given
	match StringName(battle_context.get("terrain", TERRAIN_GRASS)):
		TERRAIN_WATER:
			return "water"
		TERRAIN_CAVE:
			return "cave"
		TERRAIN_DARK_GRASS:
			return "dark_grass"
	return "grass"


## Plays the battle and ends it.
func run() -> void:
	_tree = Engine.get_main_loop() as SceneTree
	_music_before = _field_music if _music_started else TMapMusic.current()
	TGameBoot.ensure()
	TBw2SpeciesData.row("")
	built = TBw2WildSetup.build(TParty.current(), wild, engine_context(), TBag.current(), TSave.state().player_name)
	if built == null or _tree == null:
		push_warning("TBw2WildBattle: no Pokémon able to fight or no wild Pokémon; the battle does not start")
		_restore_field()
		end(RAN)
		return
	if context.has("seed"):
		built.setup.battle_seed = String(context["seed"])
	if not is_trainer() and link_client == null:
		TBw2BattleEvents.events().wild_started.emit(self)
	if map != null and is_instance_valid(map):
		_map_ticked = map.auto_tick
		map.auto_tick = false
	start_music(_tree, context.get("music") as AudioStream)
	environment = environment_of(context)
	screen = TGameScreens.open(_tree, SCREEN_ID, {"environment": environment, "terrain": String(context.get("terrain", "")),
		"period": day_period()}) as TBw2BattleScreen
	if screen == null or screen.battle_scene == null:
		push_warning("TBw2WildBattle: the screen '%s' is not a TBw2BattleScreen" % SCREEN_ID)
		_restore_field()
		end(RAN)
		return
	scene = screen.battle_scene
	var transition: TBw2EncounterTransition = TBw2EncounterTransition.current()
	var from_white: bool = transition != null and transition.effect == TBw2EncounterTransition.Effect.TRAINER
	screen.fade.color = Color(1.0, 1.0, 1.0, 1.0) if from_white else Color(0.0, 0.0, 0.0, 1.0)
	if transition != null:
		transition.release()
	_prepare_scene()
	if link_client != null:
		await _run_team(link_client, from_white)
		return
	var links: TBw2LinkBattles = TBw2LinkBattles.of(_tree)
	if links != null and links.is_leading():
		var team_client: TBattleNetClient = await links.request_team(wild, _team_foe_name(), context)
		if team_client != null:
			await _run_team(team_client, from_white)
			return
	engine = built.make_engine()
	session = TBattleSession.new(built.setup, engine)
	if built.setup.has_partners("p2"):
		for seat: String in built.setup.partner_seats("p2"):
			session.set_ai(seat, TBw2WildAI.new(built.setup.battle_seed + seat, str(context.get("foe_mechanic", ""))))
	else:
		session.set_ai("p2", TBw2WildAI.new(built.setup.battle_seed + "wild", str(context.get("foe_mechanic", ""))))
	if session.start() != OK:
		push_warning("TBw2WildBattle: the battle session did not start")
		await _leave(RAN)
		return
	client = session.client("p1")
	scene.bind(client)
	await _wait_opening_shot()
	await screen.fade_to(0.0, WHITE_FADE_IN_FRAMES / 60.0 if from_white else -1.0)
	screen.fade.color = Color(0.0, 0.0, 0.0, 0.0)
	if on_ready.is_valid():
		on_ready.call(self)
	if not scene.ended:
		await scene.finished
	await _wait_thread()
	await _after_battle()


## B2W2 starts the screen's fade-in on the same step as the wild Pokémon's opening
## (`BtlvScu_EncountWildSingle`: effect 0x231, whose camera cuts to the wild one, and
## `BtlvScu_EncountFadeIn`), so the first frame seen is already on it. The screen stays covered
## until the presenter starts that opening (`wild_appear`), `OPENING_WAIT_FRAMES` at most; without
## it the fade showed the default framing for 5 frames and the camera then jumped to the wild one.
func _wait_opening_shot() -> void:
	if is_trainer() or scene.presenter.speed <= 0.0 or scene.presenter.effects == null:
		return
	var started: Array[bool] = [false]
	var mark: Callable = func(effect: StringName, _slot: TBattleSlot) -> void:
		if effect == &"wild_appear":
			started[0] = true
	scene.presenter.effects.effect_started.connect(mark)
	for i: int in OPENING_WAIT_FRAMES:
		if started[0]:
			break
		await _tree.process_frame
	scene.presenter.effects.effect_started.disconnect(mark)


## The computer's name in a team battle: the trainer's, or the wild Pokémon's.
func _team_foe_name() -> String:
	if is_trainer():
		return str(context.get("trainer_name", ""))
	return str(TranslationServer.translate(&"LINK_WILD_NAME"))


## A team battle of a player and the one following it (`TBw2LinkBattles.request_team`): the scene
## plays the host's battle through `team_client` instead of a local session. As B2W2's link battles
## the party is not changed; a trainer beaten this way is beaten (its defeat line and prize), a lost
## one ends without blacking out.
func _run_team(team_client: TBattleNetClient, from_white: bool) -> void:
	var winner: Array[String] = [""]
	scene.allow_bag = false
	scene.allow_run = false
	scene.external_actions = false
	var links: TBw2LinkBattles = TBw2LinkBattles.of(_tree)
	var girls: Array[bool] = links.team_girls() if links != null else [TBw2LinkFollow.local_girl(), false]
	scene.presenter.own_intro = func() -> bool:
		return scene.layout != null and _team_intro(scene.layout.near_trainer, girls[0])
	scene.presenter.partner_intro = func() -> bool:
		return scene.layout != null and _team_intro(scene.layout.near_partner, girls[1])
	scene.finished.connect(func(side: String) -> void: winner[0] = side, CONNECT_ONE_SHOT)
	scene.bind(team_client)
	await screen.fade_to(0.0, WHITE_FADE_IN_FRAMES / 60.0 if from_white else -1.0)
	screen.fade.color = Color(0.0, 0.0, 0.0, 0.0)
	if not scene.ended:
		await scene.finished
	var won: bool = not winner[0].is_empty() and winner[0] != _team_foe_name()
	if won:
		_play_victory_music()
		if is_trainer():
			var key: String = str(context.get("trainer_key", ""))
			if not key.is_empty():
				TScript.set_trainer_defeated(key, true)
			await _trainer_won()
	await _leave(WON if won else LOST)


## A team battle's player seen from behind (`near_trainer` the leader on the left, `near_partner` its
## follower on the right): Rosa's sprite for a girl, Nate's for a boy. The intros look the sprites
## up when they run: the layout (doubles) is only chosen once the battle's first request arrives.
func _team_intro(trainer: TBattleTrainerSprite, girl: bool) -> bool:
	if trainer == null or not trainer.setup(TBw2TrainerClasses.back_sprite(girl)):
		return false
	trainer.speed = scene.presenter.speed
	trainer.scale = trainer.base_scale
	trainer.modulate = Color.WHITE
	trainer.visible = true
	trainer.play(0)
	return true


## The foe trainers' sprites and classes: the layout's pair for two trainers (`partner_name`), else
## its trainer; empty when a sprite is missing or its class has none imported.
func _foe_trainers() -> Array[TBattleTrainerSprite]:
	var result: Array[TBattleTrainerSprite] = []
	var layout: TBattleLayout = scene.layout if scene != null else null
	if layout == null:
		return result
	var classes: PackedStringArray = PackedStringArray([str(context.get("trainer_class", ""))])
	var sprites: Array[TBattleTrainerSprite] = [layout.foe_trainer]
	if is_pair():
		classes.append(str(context.get("partner_class", "")))
		sprites = layout.foe_pair
	if sprites.size() < classes.size():
		return result
	for i: int in classes.size():
		var trainer: TBattleTrainerSprite = sprites[i]
		if trainer == null or not trainer.setup(TBw2TrainerClasses.front_sprite(classes[i])):
			result.clear()
			return result
		result.append(trainer)
	return result


## A battle against two trainers at once (`partner_name`, `partner_class`, `partner_count`: the
## second's name, class and how many of the foes are its).
func is_pair() -> bool:
	return is_trainer() and int(context.get("partner_count", 0)) > 0


## "You are challenged by X!" (by "X and Y" for two trainers).
func _say_challenge() -> void:
	var name: String = str(context.get("trainer_name", ""))
	if is_pair():
		await _say(&"BW2_BATTLE_CHALLENGED_TWO", {"first": name, "second": str(context.get("partner_name", ""))})
	else:
		await _say(_challenge_key(), {"trainer": name})


## The trainers appear as B2W2's trainer battle opens (`BtlvScu_StepOneTrainerAppear`,
## `BtlvScu_StepTwoTrainersAppear`, effect 0x237; a class without an imported sprite only says
## the line): the message box goes, the trainers show as black shapes while the camera goes to the
## default framing, their colours come back, they play their appearing animation and "You are
## challenged by X!" shows with the foe's ball gauge; the battle goes on once the animations are
## over (0x238) and the trainers stand.
func _trainer_intro() -> void:
	var trainers: Array[TBattleTrainerSprite] = _foe_trainers()
	await trainers_appear(scene, trainers, func() -> void:
		_foe_gauge_in()
		await _say_challenge())


## The appearing of `trainers` on `battle_scene`'s stage (`_trainer_intro`; also the other player of a
## battle between players, `TBw2LinkBattle`), with `announce` awaited for the challenge line once
## they start their appearing animation; only `announce` when there is none or the battle runs at
## once (speed 0).
static func trainers_appear(battle_scene: TBattleScene, trainers: Array[TBattleTrainerSprite], announce: Callable) -> void:
	var presenter: TBattlePresenter = battle_scene.presenter
	if trainers.is_empty():
		await announce.call()
		return
	for trainer: TBattleTrainerSprite in trainers:
		trainer.speed = presenter.speed
		trainer.visible = true
		trainer.scale = trainer.base_scale
		trainer.modulate = Color.WHITE if presenter.speed <= 0.0 else Color.BLACK
	if presenter.speed <= 0.0:
		for trainer: TBattleTrainerSprite in trainers:
			trainer.play(TBattleTrainerSprite.STAND)
		await announce.call()
		return
	if battle_scene.camera != null:
		battle_scene.camera.play_effect("trainer_intro", battle_scene.slot_for("p2a"))
	presenter.hide_ui(false)
	await presenter.wait(TRAINER_UNSHADE_AT / 60.0)
	var unshade: Tween = battle_scene.create_tween()
	unshade.set_speed_scale(presenter.speed)
	unshade.set_parallel(true)
	for trainer: TBattleTrainerSprite in trainers:
		unshade.tween_property(trainer, "modulate", Color.WHITE, TRAINER_UNSHADE_FRAMES / 60.0)
	await unshade.finished
	var tree: SceneTree = battle_scene.get_tree()
	while battle_scene.camera != null and battle_scene.camera.is_busy():
		await tree.process_frame
	var appearing: Array[int] = [trainers.size()]
	for trainer: TBattleTrainerSprite in trainers:
		trainer.sequence_finished.connect(func() -> void: appearing[0] -= 1, CONNECT_ONE_SHOT)
		trainer.play(TBattleTrainerSprite.APPEAR)
	await presenter.wait(TRAINER_LINE_AFTER / 60.0)
	presenter.show_ui()
	await announce.call()
	while appearing[0] > 0:
		await tree.process_frame
	for trainer: TBattleTrainerSprite in trainers:
		if is_instance_valid(trainer):
			trainer.play(TBattleTrainerSprite.STAND)


## The trainers go as their Pokémon come out (effect 0x239): over 20 frames each shrinks to 0.8,
## moves a little and fades, then it is gone.
func _trainer_leave() -> void:
	await trainers_leave(scene)


## The visible foe trainers of `battle_scene`'s layout go (`_trainer_leave`; also `TBw2LinkBattle`).
static func trainers_leave(battle_scene: TBattleScene) -> void:
	var trainers: Array[TBattleTrainerSprite] = []
	var layout: TBattleLayout = battle_scene.layout if battle_scene != null else null
	if layout != null:
		for trainer: TBattleTrainerSprite in [layout.foe_trainer] + layout.foe_pair:
			if trainer != null and trainer.visible:
				trainers.append(trainer)
	if trainers.is_empty():
		return
	var presenter: TBattlePresenter = battle_scene.presenter
	if presenter.speed <= 0.0:
		for trainer: TBattleTrainerSprite in trainers:
			trainer.visible = false
		return
	var going: Tween = battle_scene.create_tween()
	going.set_speed_scale(presenter.speed)
	going.set_parallel(true)
	for trainer: TBattleTrainerSprite in trainers:
		going.tween_property(trainer, "scale", trainer.base_scale * 0.8, TRAINER_LEAVE_FRAMES / 60.0)
		going.tween_property(trainer, "position", trainer.position + TRAINER_LEAVE_SHIFT, TRAINER_LEAVE_FRAMES / 60.0)
		going.tween_property(trainer, "modulate:a", 2.0 / 31.0, TRAINER_LEAVE_FRAMES / 60.0)
	await going.finished
	for trainer: TBattleTrainerSprite in trainers:
		trainer.visible = false
		trainer.position -= TRAINER_LEAVE_SHIFT
		trainer.modulate = Color.WHITE
		trainer.scale = trainer.base_scale


## Effect 0x270: the beaten trainer of `class_id` comes back on the layout's trainer sprite. Null
## when there is no sprite or its class has none imported (the line is said all the same).
## `on_stage` (a trainer's Pokémon Dynamaxing, `TBattlePresenter.foe_comeback`): the camera and the
## HUD are left as the Dynamax has them.
func _trainer_back(class_id: String, on_stage: bool = false) -> TBattleTrainerSprite:
	var layout: TBattleLayout = scene.layout if scene != null else null
	var trainer: TBattleTrainerSprite = layout.foe_trainer if layout != null else null
	if trainer == null or not trainer.setup(TBw2TrainerClasses.front_sprite(class_id)):
		return null
	var presenter: TBattlePresenter = scene.presenter
	var rig: TBattleCameraRig = scene.camera.rig if scene.camera != null else null
	var come_from: Vector2 = rig.stage_shift(TRAINER_SPOT, Vector3(TRAINER_BACK_START, 0.0, 0.0)) if rig != null else Vector2.ZERO
	var slide: Vector2 = rig.stage_shift(TRAINER_SPOT, Vector3(-TRAINER_BACK_SLIDE, 0.0, 0.0)) if rig != null else Vector2.ZERO
	if not trainer.has_meta(&"spot"):
		trainer.set_meta(&"spot", trainer.position)
	var spot: Vector2 = trainer.get_meta(&"spot")
	trainer.speed = presenter.speed
	trainer.scale = trainer.base_scale
	trainer.visible = true
	trainer.play(TBattleTrainerSprite.STAND)
	if presenter.speed <= 0.0:
		trainer.position = spot + come_from + slide
		trainer.modulate = Color.WHITE
		return trainer
	trainer.position = spot + come_from
	trainer.modulate = Color(1.0, 1.0, 1.0, 0.0)
	if not on_stage:
		presenter.hide_ui(false)
	if scene.camera != null and not on_stage:
		scene.camera.move_by(Vector3(TRAINER_BACK_CAMERA, 0.0, 0.0), TRAINER_BACK_FRAMES)
	var coming: Tween = scene.create_tween()
	coming.set_speed_scale(presenter.speed)
	coming.set_parallel(true)
	coming.tween_property(trainer, "position", spot + come_from + slide, TRAINER_BACK_FRAMES / 60.0)
	coming.tween_property(trainer, "modulate:a", 1.0, TRAINER_BACK_FRAMES / 60.0)
	await coming.finished
	if not on_stage:
		presenter.show_ui()
	return trainer


## Effect 0x271: the first of two beaten trainers goes before the second comes back.
func _trainer_away(trainer: TBattleTrainerSprite) -> void:
	if not is_instance_valid(trainer):
		return
	var presenter: TBattlePresenter = scene.presenter
	if presenter.speed <= 0.0:
		trainer.visible = false
		return
	var rig: TBattleCameraRig = scene.camera.rig if scene.camera != null else null
	var slide: Vector2 = rig.stage_shift(TRAINER_SPOT, Vector3(TRAINER_BACK_SLIDE, 0.0, 0.0)) if rig != null else Vector2.ZERO
	presenter.hide_ui(false)
	if scene.camera != null:
		scene.camera.release(TRAINER_BACK_FRAMES, 0)
	var going: Tween = scene.create_tween()
	going.set_speed_scale(presenter.speed)
	going.set_parallel(true)
	going.tween_property(trainer, "position", trainer.position + slide, TRAINER_BACK_FRAMES / 60.0)
	going.tween_property(trainer, "modulate:a", TRAINER_AWAY_ALPHA, TRAINER_BACK_FRAMES / 60.0)
	await going.finished
	trainer.visible = false


## A trainer's line said when the player is about to choose, as B2W2's `CheckTrainerHintMsg`
## (`btl_client.c`): in a single battle against one trainer, at the start of each choice, the first
## time its Pokémon out is hurt (FIRST_DAMAGE, message 0x11: not at full HP), it is down to its last
## Pokémon (LAST_POKEMON_SENT, 0x13: more than one in its team, one left standing), and that one is
## at half its HP or less (LAST_POKEMON_LOW_HP, 0x14). Each line once; when several become due on
## the same choice all count as said and only the last of that order is said. Said as
## `BattleClient_ActionTrainerHint`: the trainer comes (0x270, `_trainer_back`), says it, goes
## (0x271, `_trainer_away`). B2W2's superior music on a Gym Leader's last Pokémon is not played.
func _trainer_hint() -> void:
	var due: String = trainer_line_due()
	if due.is_empty():
		return
	var shown: TBattleTrainerSprite = await _trainer_back(str(context.get("trainer_class", "")))
	await scene.presenter.say(TScript.format_text(str((context.get("battle_lines", {}) as Dictionary)[due])))
	await _trainer_away(shown)


## The trainer's line due now ("" for none), marking every due line as said.
func trainer_line_due() -> String:
	var lines: Dictionary = context.get("battle_lines", {}) as Dictionary
	if not is_trainer() or is_pair() or bool(context.get("double", false)) or lines.is_empty() or scene == null:
		return ""
	var state: TBattleState = scene.presenter.state
	var out: TBattleState.Mon = null
	var fainted: int = 0
	for key: String in state.mons:
		var mon: TBattleState.Mon = state.mons[key]
		if not state.is_own(mon.side) and mon.fainted:
			fainted += 1
	for position: String in state.active:
		var mon: TBattleState.Mon = state.active[position]
		if mon != null and not state.is_own(mon.side):
			out = mon
	if out == null or out.fainted or out.max_hp <= 0:
		return ""
	var last: bool = wild.size() > 1 and wild.size() - fainted == 1
	var half: bool = out.hp * 2 <= out.max_hp
	var checks: Dictionary = {"FIRST_DAMAGE": out.hp < out.max_hp, "LAST_POKEMON_SENT": last, "LAST_POKEMON_LOW_HP": last and half}
	var due: String = ""
	for event: String in ["FIRST_DAMAGE", "LAST_POKEMON_SENT", "LAST_POKEMON_LOW_HP"]:
		if lines.has(event) and not _lines_said.has(event) and bool(checks[event]):
			_lines_said[event] = true
			due = event
	return due


## A trainer's battle (`context.trainer`): the foes are its team, sent out one after another; no
## running and no Balls; 1.5 times the experience; the prize money after winning.
func is_trainer() -> bool:
	return bool(context.get("trainer", false))


## After beating a trainer, as B2W2's `BattleClient_ExitTrainerBattle`: "You defeated …!", then each
## trainer comes back (0x270, `_trainer_back`) and says its defeat text, the first going (0x271,
## `_trainer_away`) before the second comes; then the prize money (`prize_money`), added to the bag.
func _trainer_won() -> void:
	var name: String = str(context.get("trainer_name", ""))
	if is_pair():
		await _say(&"BW2_BATTLE_TRAINERS_DEFEATED", {"first": name, "second": str(context.get("partner_name", ""))})
	else:
		await _say(&"BW2_BATTLE_TRAINER_DEFEATED", {"trainer": name})
	var classes: PackedStringArray = PackedStringArray([str(context.get("trainer_class", ""))])
	if is_pair():
		classes.append(str(context.get("partner_class", "")))
	var keys: PackedStringArray = PackedStringArray(["defeat_text", "partner_defeat_text"])
	var shown: TBattleTrainerSprite = null
	for i: int in classes.size():
		if shown != null:
			await _trainer_away(shown)
		shown = await _trainer_back(classes[i])
		var defeat: String = str(context.get(keys[i], ""))
		if not defeat.is_empty():
			await scene.presenter.say(TScript.format_text(tr(defeat)))
	var second: int = int(context.get("partner_count", 0)) if is_pair() else 0
	prize = prize_money(wild.slice(0, wild.size() - second), int(context.get("money_base", DEFAULT_MONEY_BASE)))
	if second > 0:
		prize += prize_money(wild.slice(wild.size() - second), int(context.get("partner_money_base", DEFAULT_MONEY_BASE)))
	if prize > 0:
		TBag.current().add_money(prize)
		await _say(&"BW2_BATTLE_PRIZE_MONEY", {"player": player_name(), "money": prize})


## The prize of a trainer: 4 times the last Pokémon's level times its class's base money (as the GBA
## and DS games pay).
static func prize_money(team: Array[TPokemon], money_base: int) -> int:
	if team.is_empty():
		return 0
	return 4 * team[team.size() - 1].level * maxi(0, money_base)


## The context the engine needs (capture and running), with the clock's night when not given.
## The battle's weather and terrain for a weather of the map (`TMapProperties.Weather`), as La Base
## de Sky's `pbPrepareBattle` maps `$game_screen.weather_type`: rain, downpour and thunderstorm to
## rain, snow and blizzard to snow (Sky's `HAIL_WEATHER_TYPE` 1, its Snowstorm: Showdown's
## `snowscape`), sandstorm to sandstorm, harsh sun to sun; with `OVERWORLD_WEATHER_SETS_BATTLE_TERRAIN`
## (generation 8 on) a thunderstorm also brings Electric Terrain and fog Misty Terrain. Showdown has
## no fog weather. Keys `battle_weather`, `battle_terrain` (only those that apply).
static func field_of(map_weather: int) -> Dictionary:
	match map_weather:
		TMapProperties.Weather.RAIN, TMapProperties.Weather.DOWNPOUR:
			return {"battle_weather": "raindance"}
		TMapProperties.Weather.THUNDERSTORM:
			return {"battle_weather": "raindance", "battle_terrain": "electricterrain"}
		TMapProperties.Weather.SNOW, TMapProperties.Weather.BLIZZARD:
			return {"battle_weather": "snowscape"}
		TMapProperties.Weather.SANDSTORM:
			return {"battle_weather": "sandstorm"}
		TMapProperties.Weather.HARSH_SUN:
			return {"battle_weather": "sunnyday"}
		TMapProperties.Weather.FOG:
			return {"battle_terrain": "mistyterrain"}
	return {}


## A raid (`context` key `raid`): the wild Pokémon is Dynamaxed from the start to the end.
func is_raid() -> bool:
	return bool(context.get("raid", false))


func engine_context() -> Dictionary:
	var result: Dictionary = context.duplicate()
	var terrain: StringName = StringName(context.get("terrain", TERRAIN_GRASS))
	if not result.has("dark_grass"):
		result["dark_grass"] = terrain == TERRAIN_DARK_GRASS
	if not result.has("dark_place"):
		result["dark_place"] = terrain == TERRAIN_CAVE
	if not result.has("night"):
		result["night"] = is_night(TBw2Season.current(), int(Time.get_time_dict_from_system()["hour"]))
	if not result.has("dex_caught"):
		result["dex_caught"] = TBw2Pokedex.shared().caught_count()
	if not result.has("caught_species"):
		result["caught_species"] = TBw2Pokedex.shared().caught_species()
	if not result.has("capture_exp"):
		result["capture_exp"] = TGameFlags.flag(TBw2Flags.CAPTURE_EXP)
	if not result.has("dynamax"):
		result["dynamax"] = TGameFlags.flag(TBw2Flags.BATTLE_DYNAMAX)
	if not result.has("terastal"):
		result["terastal"] = TGameFlags.flag(TBw2Flags.BATTLE_TERA)
	if not result.has("battle_weather") and not result.has("battle_terrain"):
		result.merge(field_of(TWeather.current(map)))
	return result


func player_name() -> String:
	var name: String = TSave.state().player_name
	return name if not name.is_empty() else str(TranslationServer.translate(&"BW2_BATTLE_PLAYER"))


## The places of a party for its ball gauge (B2W2's `BtlvScu_SetupBallGauge`): a fainted Pokémon,
## one with a status, one that cannot fight (an egg) shown as an empty place, or one that can.
static func gauge_states(members: Array[TPokemon]) -> Array[int]:
	var states: Array[int] = []
	for member: TPokemon in members.slice(0, 6):
		if member.egg:
			states.append(TBattleBallGauge.State.EMPTY)
		elif member.is_fainted():
			states.append(TBattleBallGauge.State.FAINTED)
		elif not member.status.is_empty():
			states.append(TBattleBallGauge.State.STATUS)
		else:
			states.append(TBattleBallGauge.State.ABLE)
	return states


## "You are challenged by X!", in the plural for a trainer that is two people (a double battle
## trainer).
func _challenge_key() -> StringName:
	return &"BW2_BATTLE_CHALLENGED_PAIR" if bool(context.get("double", false)) and not is_pair() else &"BW2_BATTLE_CHALLENGED"


## The player's trainer, seen from behind, comes in as its ball gauge slides in (effect 0x232:
## `SetTrainer` at place 8, standing); false when the layout has no place for it or its sprite is
## not imported.
func _player_intro() -> bool:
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


## The foe trainer's ball gauge slides in with its challenge (`BtlvScu_StepOneTrainerAppear`).
func _foe_gauge_in() -> void:
	if scene.foe_ball_gauge != null and scene.presenter.speed > 0.0:
		scene.foe_ball_gauge.slide_in(_foe_gauge_states())


## The foe's gauge places: its team's, or for two trainers three places each (B2W2 shows at most
## three of each party), the first's then the second's.
func _foe_gauge_states() -> Array[int]:
	if not is_pair():
		return gauge_states(wild)
	var second: int = int(context.get("partner_count", 0))
	var first: Array[TPokemon] = wild.slice(0, wild.size() - second)
	var other: Array[TPokemon] = wild.slice(wild.size() - second)
	var states: Array[int] = gauge_states(first.slice(0, 3))
	while states.size() < 3:
		states.append(TBattleBallGauge.State.EMPTY)
	states.append_array(gauge_states(other.slice(0, 3)))
	return states


func _prepare_scene() -> void:
	scene.external_actions = true
	scene.allow_bag = true
	scene.allow_run = bool(context.get("can_run", true))
	scene.final_choices = FINAL_CHOICES
	scene.set_raid(is_raid())
	if is_trainer() and not (context.get("battle_lines", {}) as Dictionary).is_empty():
		scene.before_request = _trainer_hint
	if scene.command_menu != null:
		scene.command_menu.confirm_run = false
	var presenter: TBattlePresenter = scene.presenter
	presenter.foe_name_key = &"BW2_BATTLE_WILD_NAME"
	presenter.foe_appear_key = &"BW2_BATTLE_WILD_APPEARED"
	presenter.foes_first = true
	presenter.raid = is_raid()
	presenter.raid_gigantamax = is_raid() and not wild.is_empty() and wild[0].gigantamax
	presenter.announce_end = false
	if is_trainer():
		presenter.foe_name_key = &"BATTLE_FOE_NAME"
		presenter.foe_appear_key = &""
		presenter.foe_pair = bool(context.get("double", false)) and not is_pair()
		if is_pair():
			presenter.foe_names = PackedStringArray([str(context.get("trainer_name", "")), str(context.get("partner_name", ""))])
		presenter.foe_intro = _trainer_intro
		presenter.foe_leave = _trainer_leave
		presenter.foe_comeback = func() -> TBattleTrainerSprite:
			return await _trainer_back(str(context.get("trainer_class", "")), true)
		presenter.foe_comeback_leave = func() -> void:
			await trainers_leave(scene)
	presenter.exp_fraction_for = exp_fraction
	presenter.own_intro = _player_intro
	presenter.ball_states = func(own: bool) -> Array[int]:
		return gauge_states(TParty.current().members if own else wild)
	if context.has("speed"):
		presenter.speed = float(context["speed"])
	presenter.custom_events = {
		TBw2WildEngine.EVENT_BALL: _play_ball,
		TBw2WildEngine.EVENT_RUN: _play_run,
		TBw2WildEngine.EVENT_ITEM: _play_item,
		TBw2WildEngine.EVENT_HEALED: _play_healed,
		TBw2WildEngine.EVENT_CURED: _play_cured,
		TBw2WildEngine.EVENT_REVIVED: _play_healed,
		TBw2WildEngine.EVENT_EXP: _play_exp,
		TBw2WildEngine.EVENT_LEVEL: _play_level,
		TBw2WildEngine.EVENT_LEARN: _play_learn,
		TBw2WildEngine.EVENT_NO_LEARN: _play_no_learn,
		TBw2WildEngine.EVENT_RAID_SHIELD: _play_raid_shield,
		TBw2WildEngine.EVENT_RAID_BREAK: _play_raid_break,
		TBw2WildEngine.EVENT_RAID_AGAIN: _play_raid_again,
	}
	presenter.event_played.connect(_on_event)
	scene.bag_requested.connect(_on_bag)
	scene.run_requested.connect(_on_run)
	scene.summary_requested.connect(_on_summary)
	scene.heal_requested.connect(_on_heal)


func _text(key: StringName, values: Dictionary = {}) -> String:
	return str(TranslationServer.translate(key)).format(TPokemonText.with_move(values))


func _say(key: StringName, values: Dictionary = {}) -> void:
	await scene.presenter.say(_text(key, values))


## Tells the rest of the game what the battle shows (`TBw2BattleEvents`): a foe sent out or changing
## form, a foe fainted, a party Pokémon fainted.
func _on_event(event: TBattleEvent) -> void:
	var ident: String = event.arg(0)
	if ident.length() < 2:
		return
	var side: String = ident.substr(0, 2)
	var foe: bool = side == "p2" or side == "p4"
	var name: String = ident.substr(ident.find(": ") + 2) if ident.contains(": ") else ident
	match event.type:
		"switch", "drag", "replace", "detailschange":
			if not foe:
				return
			var details: PackedStringArray = event.arg(1).split(", ")
			var species: String = details[0] if not details.is_empty() else ""
			_foe_species[side + name] = species
			TBw2BattleEvents.events().foe_seen.emit(species, "F" if details.has("F") else ("M" if details.has("M") else "N"),
				details.has("shiny"), self)
		"faint":
			if foe:
				TBw2BattleEvents.events().foe_defeated.emit(str(_foe_species.get(side + name, name)), self)
			elif side == "p1":
				var member: TPokemon = _fainted_member(name)
				if member != null:
					TBw2BattleEvents.events().party_fainted.emit(member, self)


## The party member named `name` that fainted now: the first in the battle team with that name not
## already reported fainted in this battle.
func _fainted_member(name: String) -> TPokemon:
	var party: TParty = TParty.current()
	for position: int in built.indices.size():
		var member: TPokemon = party.at(built.indices[position])
		if member == null or _fainted_reported.has(member):
			continue
		if member.display_name() == name or member.species == name or member.species_name() == name:
			_fainted_reported[member] = true
			return member
	return null


func _item_name(id: String) -> String:
	var item: TItem = TItems.item(StringName(id))
	return item.display_name() if item != null else id


func _play_ball(event: TBattleEvent) -> void:
	var presenter: TBattlePresenter = scene.presenter
	await _say(&"BW2_BATTLE_USED_ITEM", {"player": player_name(), "item": _item_name(event.arg(1))})
	var shakes: int = int(event.arg(2, "0"))
	var is_caught: bool = event.arg(3) == "1"
	var slot: TBattleSlot = scene.slot_for(TBattleState.position_of(event.actor))
	if slot != null and slot.hp_box != null and is_caught:
		slot.hp_box.visible = false
	var camera: TBattleCamera = scene.camera if presenter.speed > 0.0 else null
	if slot != null:
		if camera != null:
			await presenter.hide_ui(true)
			camera.play_effect_between("ball", scene.slot_for("p1a"), slot)
		await scene.presenter.effects.throw_ball(slot, shakes, is_caught, BattleUtils.to_id(event.arg(1)))
		if camera != null:
			presenter.show_ui()
	if not is_caught:
		if camera != null:
			camera.release(20, 0)
		await _say(BALL_MESSAGES[clampi(shakes, 0, BALL_MESSAGES.size() - 1)])
		return
	var mon: TBattleState.Mon = presenter.state.mon_of(event.actor)
	var fanfare: bool = capture_fanfare != null and presenter.speed > 0.0
	if fanfare:
		TMapMusic.stop()
		_play_fanfare(capture_fanfare)
	await _say(&"BW2_BATTLE_GOTCHA", {"pokemon": mon.name if mon != null else event.actor_name()})
	if fanfare:
		await _fanfare_over()
		_play_victory_music()
	if camera != null:
		await camera.release(40, 0)


func _play_run(event: TBattleEvent) -> void:
	if event.arg(1) == TBw2Escape.RESULT_FAILED:
		await _say(&"BW2_BATTLE_COULDNT_ESCAPE")
		return
	if event.arg(2) == "item":
		await _say_with_sound(&"BW2_BATTLE_FLED_USING", {"pokemon": scene.presenter.name_of(event.actor), "item": _item_name(event.arg(3))}, escape_sound)
		return
	await _say_with_sound(&"BW2_BATTLE_GOT_AWAY", {}, escape_sound)


## Says a line and plays `sound` once it is written, as B2W2's lines with a sound effect
## (`BattleClient_ScMsgStdSE`: `GFL_SndSEPlay` when the message is just done).
func _say_with_sound(key: StringName, args: Dictionary, sound: AudioStream) -> void:
	var box: TBattleMessageBox = scene.message_box
	var play: Callable = func() -> void: TAudio.play_ui(sound)
	var waits: bool = sound != null and box != null and scene.presenter.speed > 0.0
	if waits:
		box.typed.connect(play, CONNECT_ONE_SHOT)
	await _say(key, args)
	if waits and box.typed.is_connected(play):
		box.typed.disconnect(play)
		play.call()


func _play_item(event: TBattleEvent) -> void:
	await _say(&"BW2_BATTLE_USED_ITEM", {"player": player_name(), "item": _item_name(event.arg(1))})


func _play_healed(event: TBattleEvent) -> void:
	await _set_condition(event.actor, event.arg(1))
	await _say(&"BW2_BATTLE_HP_RESTORED", {"pokemon": scene.presenter.name_of(event.actor)})


## A raid's barrier goes up on the foe's box (`TBattleHpBox.raid_shield`) with its line.
func _play_raid_shield(event: TBattleEvent) -> void:
	var box: TBattleHpBox = _hp_box(event.actor)
	await _say(&"BW2_BATTLE_RAID_SHIELD", {"pokemon": scene.presenter.name_of(event.actor)})
	if box != null and box.raid_shield != null:
		await box.raid_shield.raise(int(event.arg(1)))


## Segments of a raid's barrier break; the line when none is left (its defences falling come next).
func _play_raid_break(event: TBattleEvent) -> void:
	var box: TBattleHpBox = _hp_box(event.actor)
	var left: int = int(event.arg(1))
	if box != null and box.raid_shield != null:
		await box.raid_shield.break_to(left)
	if left == 0:
		await _say(&"BW2_BATTLE_RAID_SHIELD_GONE", {"pokemon": scene.presenter.name_of(event.actor)})


## A raid's foe acts again this turn.
func _play_raid_again(event: TBattleEvent) -> void:
	await _say(&"BW2_BATTLE_RAID_AGAIN", {"pokemon": scene.presenter.name_of(event.actor)})


func _play_cured(event: TBattleEvent) -> void:
	var mon: TBattleState.Mon = scene.presenter.state.mon_of(event.actor)
	if mon != null:
		mon.status = ""
		_refresh(event.actor)
	await _say(CURE_MESSAGES.get(event.arg(1), &"BW2_BATTLE_CURED_POISON"), {"pokemon": scene.presenter.name_of(event.actor)})


## "Gained N Exp. Points!" while the experience bar fills toward the next level (stopping full when
## a level is reached; `_play_level` takes it on), as B2W2 does.
func _play_exp(event: TBattleEvent) -> void:
	if not is_trainer() and _foes_standing() == 0:
		_play_victory_music()
	var key: StringName = &"BW2_BATTLE_GAINED_BOOSTED_EXP" if event.arg(2) == "1" else &"BW2_BATTLE_GAINED_EXP"
	var before: int = int(event.arg(3))
	var begin: int = int(event.arg(4))
	var next: int = int(event.arg(5))
	var box: TBattleHpBox = _hp_box(event.actor)
	if box != null and next > begin:
		box.set_exp(float(before - begin) / (next - begin), 0.0)
	await _say(key, {"pokemon": scene.presenter.name_of(event.actor), "amount": int(event.arg(1))})
	if box != null and next > begin:
		var after: int = mini(before + int(event.arg(1)), next)
		await _finish_fill(box.set_exp(float(after - begin) / (next - begin), _exp_seconds(after - before, next - begin)))


## The victory music, once. Against wild Pokémon B2W2 starts it as soon as the last one faints,
## before the experience is given (`ServerControl_CheckExpGain`), so `_play_exp` calls it; any other
## win gets it when the battle is over.
func _play_victory_music() -> void:
	if _victory_played or (victory_music == null and not context.has("victory_music")):
		return
	_victory_played = true
	var stream: AudioStream = context.get("victory_music", victory_music) as AudioStream
	TMapMusic.play(_tree, stream)


func _foes_standing() -> int:
	var standing: int = 0
	var state: TBattleState = scene.presenter.state
	for position: String in state.active:
		var mon: TBattleState.Mon = state.active[position]
		if mon != null and not state.is_own(mon.side) and not mon.fainted:
			standing += 1
	return standing


## The stats window of a level gained (`TBw2LevelUpWindow`, B2W2's statWin): what each stat gained,
## then the new stats, a press each. Only with a player to press (`interactive`).
func _show_level_stats(event: TBattleEvent) -> void:
	var position: int = _team_position(event.actor)
	var member: TPokemon = TParty.current().at(built.indices[position]) if position >= 0 else null
	var hud: Node = scene.get_node_or_null(^"Ui/Hud")
	if not interactive or member == null or hud == null or scene.presenter.speed <= 0.0:
		return
	var probe: TPokemon = member.duplicate_pokemon()
	probe.level = int(event.arg(1)) - 1
	var before: Dictionary[String, int] = probe.stats()
	probe.level = int(event.arg(1))
	await TBw2LevelUpWindow.run(hud, LEVEL_WINDOW_AT, before, probe.stats())


## The line of a level gained with its fanfare, as B2W2 (`BattleClient_ScExpGain`): once the line is
## written the music is held and `level_up_fanfare` plays; the battle goes on when both the line
## and the fanfare are over, and the music with it.
func _say_level(text: String) -> void:
	var presenter: TBattlePresenter = scene.presenter
	var box: TBattleMessageBox = scene.message_box
	var fanfare: bool = level_up_fanfare != null and presenter.speed > 0.0 and box != null
	if fanfare:
		box.typed.connect(_play_level_fanfare, CONNECT_ONE_SHOT)
	await presenter.say(text)
	if not fanfare:
		return
	if box.typed.is_connected(_play_level_fanfare):
		box.typed.disconnect(_play_level_fanfare)
		_play_level_fanfare()
	await _fanfare_over()
	TMapMusic.set_paused(false)


func _play_level_fanfare() -> void:
	TMapMusic.set_paused(true)
	_play_fanfare(level_up_fanfare)


## Plays a fanfare on the music bus, on the battle's own player (the map music is held or stopped by
## the caller).
func _play_fanfare(stream: AudioStream) -> void:
	if _fanfare_player == null or not is_instance_valid(_fanfare_player):
		_fanfare_player = AudioStreamPlayer.new()
		_fanfare_player.bus = TMapMusic.BUS if AudioServer.get_bus_index(TMapMusic.BUS) >= 0 else &"Master"
		scene.add_child(_fanfare_player)
	_fanfare_player.stream = stream
	_fanfare_player.play()


## Waits for the fanfare playing to end.
func _fanfare_over() -> void:
	while _fanfare_player != null and is_instance_valid(_fanfare_player) and _fanfare_player.playing:
		await _tree.process_frame


## Waits for a filling bar to end.
func _finish_fill(fill: Tween) -> void:
	if fill != null and fill.is_valid() and fill.is_running():
		await fill.finished


## The bar fills a level's whole width in `EXP_FILL_SECONDS` (scaled by the presenter's speed).
func _exp_seconds(amount: int, width: int) -> float:
	var speed: float = scene.presenter.speed
	if speed <= 0.0 or width <= 0:
		return 0.0
	return EXP_FILL_SECONDS * clampf(float(amount) / width, 0.15, 1.0) / speed


## How far the party member a battle ident names (by its name) is toward its next level, or -1.
func exp_fraction(ident: String) -> float:
	var shown: String = ident.get_slice(": ", 1) if ident.contains(": ") else ident
	for member: TPokemon in TParty.current().members:
		if member.display_name() == shown or member.species == shown:
			var begin: int = member.experience_at(member.level)
			var next: int = member.experience_at(member.level + 1) if member.level < 100 else begin
			# At level 100 B2W2's bar stays empty (btlv_gauge.c sets the level's EXP to 0).
			return clampf(float(member.experience - begin) / (next - begin), 0.0, 1.0) if next > begin else 0.0
	return -1.0


func _hp_box(ident: String) -> TBattleHpBox:
	var slot: TBattleSlot = scene.slot_for(TBattleState.position_of(ident))
	return slot.hp_box if slot != null else null


func _play_level(event: TBattleEvent) -> void:
	var box: TBattleHpBox = _hp_box(event.actor)
	if box != null and box.exp_full_sound != null:
		await scene.presenter.wait(box.exp_full_sound.get_length())
	var mon: TBattleState.Mon = scene.presenter.state.mon_of(event.actor)
	if mon != null:
		mon.level = int(event.arg(1))
		mon.set_condition(event.arg(2) + (" " + mon.status if not mon.status.is_empty() else ""))
		_refresh(event.actor)
		var slot: TBattleSlot = scene.slot_for(TBattleState.position_of(event.actor))
		if slot != null and slot.hp_box != null and slot.mon == mon:
			await slot.hp_box.set_hp(mon.hp, mon.max_hp, 0.0)
	var begin: int = int(event.arg(3))
	var next: int = int(event.arg(4))
	var now: int = int(event.arg(5))
	if box != null and next > begin:
		box.set_exp(0.0, 0.0)
	await _say_level(_text(&"BW2_BATTLE_GREW_LEVEL", {"pokemon": scene.presenter.name_of(event.actor), "level": int(event.arg(1))}))
	await _show_level_stats(event)
	if box != null and next > begin:
		var reached: int = mini(now, next)
		await _finish_fill(box.set_exp(float(reached - begin) / (next - begin), _exp_seconds(reached - begin, next - begin)))
	if TGameFlags.flag(TBw2Flags.BATTLE_EVOLUTION):
		await _evolve_now(event)


## With `FLAG_BATTLE_EVOLUTION`: the member that grew evolves now, its evolution scene over the
## battle; evolved, the simulator's Pokémon and the one on the field become the new species.
func _evolve_now(event: TBattleEvent) -> void:
	var position: int = _team_position(event.actor)
	if position < 0:
		return
	var member: TPokemon = TParty.current().at(built.indices[position])
	member.level = int(event.arg(1))
	member.experience = maxi(member.experience, int(event.arg(5)))
	var target: String = TBw2Evolution.by_level(member)
	if target.is_empty():
		return
	var mon: TBattleState.Mon = scene.presenter.state.mon_of(event.actor)
	var old_max: int = member.max_hp()
	if not await TBw2EvolutionScreen.play(_tree, member, target):
		return
	_levels_before[member] = member.level
	var hp: int = mon.hp if mon != null else member.hp
	var new_hp: int = clampi(hp + member.max_hp() - old_max, 0 if hp <= 0 else 1, member.max_hp())
	engine.evolve_member(position, member.species, member.moves, member.max_hp(), new_hp)
	if mon == null:
		return
	mon.species = member.species
	mon.display_species = member.species_name()
	mon.name = member.display_name()
	mon.max_hp = member.max_hp()
	mon.hp = new_hp
	var slot: TBattleSlot = scene.slot_for(TBattleState.position_of(event.actor))
	if slot != null and slot.mon == mon:
		var sheet: TSpeciesSheet = scene.sheet_for(mon, slot.near)
		slot.set_sheet(sheet, scene.tint_for(mon, sheet.texture if sheet != null else null))
		if slot.hp_box != null:
			slot.hp_box.show_mon(mon)


## The battle-team position of the player's Pokémon `ident` ("p1a: Snivy"), or -1.
func _team_position(ident: String) -> int:
	if not ident.begins_with("p1"):
		return -1
	var name: String = ident.substr(ident.find(": ") + 2)
	var party: TParty = TParty.current()
	for position: int in built.indices.size():
		var member: TPokemon = party.at(built.indices[position])
		if member != null and (member.display_name() == name or member.species == name or member.species_name() == name):
			return position
	return -1


func _play_learn(event: TBattleEvent) -> void:
	await _say(&"BW2_BATTLE_LEARNED", {"pokemon": scene.presenter.name_of(event.actor), "move": event.arg(1)})


## A move the Pokémon has no room for. The player is asked, as B2W2 (`BattleClient_LearnMoveSeq`,
## here `TBw2MoveLearning`): forget one of the four for it, or give it up. Without a player to ask
## (`interactive` off) it is not learned.
func _play_no_learn(event: TBattleEvent) -> void:
	var position: int = _team_position(event.actor)
	var member: TPokemon = TParty.current().at(built.indices[position]) if position >= 0 else null
	if not interactive or member == null:
		var values: Dictionary = {"pokemon": scene.presenter.name_of(event.actor), "move": event.arg(1)}
		await _say(&"BW2_BATTLE_WANTS_TO_LEARN", values)
		await _say(&"BW2_BATTLE_DID_NOT_LEARN", values)
		return
	var record: Dictionary = engine.results[position] if position < engine.results.size() else {}
	for learned: Variant in record.get("learned", []):
		if not member.knows_move(String(learned)):
			member.learn_move(String(learned))
	var move_id: String = BattleUtils.to_id(event.arg(1))
	scene.message_box.visible = false
	var taken: bool = await TBw2MoveLearning.learn(_tree, member, move_id)
	scene.message_box.visible = true
	if taken:
		engine.replace_move(position, member.moves.find(move_id), move_id)


func _set_condition(ident: String, condition: String) -> void:
	var mon: TBattleState.Mon = scene.presenter.state.mon_of(ident)
	if mon == null:
		return
	var status: String = mon.status
	mon.set_condition(condition + (" " + status if not status.is_empty() else ""))
	_refresh(ident)
	var slot: TBattleSlot = scene.slot_for(TBattleState.position_of(ident))
	if slot != null and slot.hp_box != null and slot.mon == mon:
		await slot.hp_box.set_hp(mon.hp, mon.max_hp, scene.presenter.hp_time / scene.presenter.speed if scene.presenter.speed > 0.0 else 0.0)


func _refresh(ident: String) -> void:
	var mon: TBattleState.Mon = scene.presenter.state.mon_of(ident)
	var slot: TBattleSlot = scene.slot_for(TBattleState.position_of(ident))
	if mon != null and slot != null and slot.hp_box != null and slot.mon == mon:
		slot.hp_box.refresh(mon)


## Run: refused at once when the battle does not allow it or the Pokémon is trapped (without a
## Smoke Ball or Run Away), as `BattleClient_ActionSelectEscape`; otherwise the engine rolls it.
func _on_run(slot: int) -> void:
	var request: TBattleRequest = scene.request
	if not bool(context.get("can_run", true)):
		await _say(&"BW2_BATTLE_NO_RUNNING")
		scene.reopen_command()
		return
	if request != null and slot < request.active.size() and request.active[slot].trapped:
		var member: TBattleRequest.TeamMember = request.team[slot] if slot < request.team.size() else null
		var sure: String = TBw2Escape.sure(member.item if member != null else "", member.ability if member != null else "")
		if sure.is_empty():
			await _say(&"BW2_BATTLE_CANT_ESCAPE")
			scene.reopen_command()
			return
	scene.commit_action(TBw2WildEngine.RUN_CHOICE)


## Bag: the bag screen in choose mode; a Ball is thrown, a medicine asks for a Pokémon, anything
## else cannot be used now.
## The summary screen over the battle, on the party member the battle's `ident` names, as the
## battle has it now; the party menu stays open behind it.
func _on_summary(ident: String, moves: bool) -> void:
	var position: int = _team_position(ident)
	if position < 0 or screen == null:
		return
	_sync_party()
	var focused: Control = _tree.root.gui_get_focus_owner()
	var summary: TGameScreen = screen.open(SUMMARY_SCREEN, {"party": TParty.current(), "index": built.indices[position],
		"page": SUMMARY_MOVES_PAGE if moves else SUMMARY_STATS_PAGE})
	if summary == null:
		return
	await summary.closed
	if focused != null and is_instance_valid(focused) and focused.is_visible_in_tree():
		focused.grab_focus()


## HEAL from the party menu: the medicine pocket for that Pokémon; an item that would do nothing
## says so and the bag stays open. Backing out returns to its options.
func _on_heal(ident: String, team_position: int) -> void:
	var position: int = _team_position(ident)
	if position < 0 or scene.bag_menu == null:
		return
	_sync_party()
	var party_index: int = built.indices[position]
	var pokemon: TPokemon = TParty.current().at(party_index)
	var validate: Callable = func(asked: String) -> String:
		var item: TItem = TItems.item(StringName(asked))
		if item == null or item.field_effect != TBw2Items.EFFECT_MEDICINE:
			return String(TBw2WildEngine.REJECT_NO_EFFECT)
		return medicine_reason(pokemon, party_index, item)
	var item_id: String = await scene.choose_bag_item(TBattleBagMenu.POCKETS.find(TBattleBagMenu.MEDICINE), validate)
	if item_id.is_empty():
		scene.reopen_party_options(team_position)
		return
	TBag.current().remove(StringName(item_id))
	scene.commit_action("%s %s %d" % [TBw2WildEngine.ITEM_CHOICE, item_id, position + 1])


func _on_bag(_slot: int) -> void:
	var chosen: Variant = null
	if scene.bag_menu != null:
		var picked: String = await scene.choose_bag_item(-1, bag_refusal)
		if not picked.is_empty():
			chosen = picked
	else:
		var bag_screen: TGameScreen = screen.open(BAG_SCREEN, {"mode": "choose", "pockets": BAG_POCKETS, "prompt": "BW2_BATTLE_BAG_PROMPT"})
		if bag_screen == null:
			scene.reopen_command()
			return
		chosen = await bag_screen.closed
		await _tree.process_frame
	if chosen == null:
		scene.reopen_command()
		return
	var choice: String = await use_item(String(chosen))
	if choice.is_empty():
		scene.reopen_command()
		return
	scene.commit_action(choice)


## The choice for using `item_id` from the bag now, after asking what it needs; "" when it cannot
## be used (the reason was said). The item leaves the bag here.
func use_item(item_id: String) -> String:
	var item: TItem = TItems.item(StringName(item_id))
	if item == null:
		return ""
	var bag: TBag = TBag.current()
	if item.tags.has(TBw2Items.TAG_BALL):
		var refusal: StringName = ball_refusal()
		if refusal != &"":
			await _say(refusal)
			return ""
		bag.remove(StringName(item_id))
		return "%s %s" % [TBw2WildEngine.BALL_CHOICE, item_id]
	if item.has_tag(TBw2Items.TAG_BATTLE_ITEM):
		var refusal: String = engine.battle_item_refusal(scene.current_slot(), item_id)
		if not refusal.is_empty():
			await _say(StringName(refusal))
			return ""
		bag.remove(StringName(item_id))
		return "%s %s %d" % [TBw2WildEngine.ITEM_CHOICE, item_id, scene.current_slot() + 1]
	if item.field_effect == TBw2Items.EFFECT_MEDICINE:
		var position: int = await _choose_member(item)
		if position < 0:
			return ""
		bag.remove(StringName(item_id))
		return "%s %s %d" % [TBw2WildEngine.ITEM_CHOICE, item_id, position + 1]
	await _say(&"BW2_BATTLE_BAG_NOT_NOW")
	return ""


## Why `item_id` cannot be used from the battle's bag now (a translation key), or "": the bag shows
## it and stays open. Medicine is checked once its Pokémon is chosen.
func bag_refusal(item_id: String) -> String:
	var item: TItem = TItems.item(StringName(item_id))
	if item == null:
		return String(TBw2WildEngine.REJECT_NO_EFFECT)
	if item.tags.has(TBw2Items.TAG_BALL):
		return String(ball_refusal())
	if item.has_tag(TBw2Items.TAG_BATTLE_ITEM):
		return engine.battle_item_refusal(scene.current_slot(), item_id)
	if item.field_effect == TBw2Items.EFFECT_MEDICINE:
		return ""
	return "BW2_BATTLE_BAG_NOT_NOW"


## Why a Ball cannot be thrown now (`BtlvCore_StartItemSelect`, `BBagMain_CheckUse`), or &"".
func ball_refusal() -> StringName:
	if is_trainer():
		return &"BW2_BATTLE_BALL_TRAINER"
	if is_raid():
		return StringName(TBw2WildEngine.REJECT_RAID)
	var rule: String = str(context.get(TBw2Nuzlocke.CONTEXT_REFUSAL, ""))
	if not rule.is_empty():
		return StringName(rule)
	if TParty.current().is_full() and TPokemonBoxes.shared().is_full():
		return &"BW2_BATTLE_BALL_NO_ROOM"
	var standing: int = 0
	var state: TBattleState = scene.presenter.state
	for position: String in state.active:
		var mon: TBattleState.Mon = state.active[position]
		if mon != null and not state.is_own(mon.side) and not mon.fainted:
			standing += 1
	if standing > 1:
		return TBw2WildEngine.REJECT_TWO_TARGETS
	return &""


## Asks for the party member a medicine is used on; returns its position in the battle team, or -1.
func _choose_member(item: TItem) -> int:
	_sync_party()
	if scene.party_menu != null:
		var position: int = await scene.choose_member(TBw2ItemEffects.KEY_PROMPT)
		if position <= 0 or position > built.indices.size():
			return -1
		var party_index: int = built.indices[position - 1]
		var reason: String = medicine_reason(TParty.current().at(party_index), party_index, item)
		if not reason.is_empty():
			await _say(StringName(reason))
			return -1
		return position - 1
	var chooser: TGameScreen = screen.open(PARTY_SCREEN, {"mode": "choose", "prompt": TBw2ItemEffects.KEY_PROMPT,
		"validate": medicine_reason.bind(item)})
	if chooser == null:
		return -1
	var chosen: Variant = await chooser.closed
	await _tree.process_frame
	if not chosen is int:
		return -1
	return built.indices.find(int(chosen))


## The reason (a translation key) `item` would do nothing for `pokemon`, or "".
func medicine_reason(pokemon: TPokemon, index: int, item: TItem) -> String:
	if not built.indices.has(index) or pokemon == null:
		return String(TBw2WildEngine.REJECT_NO_EFFECT)
	var copy: TPokemon = pokemon.duplicate_pokemon()
	return "" if not TBw2ItemEffects.apply(copy, item.effect_params).is_empty() else String(TBw2WildEngine.REJECT_NO_EFFECT)


## The party's HP, status and PP as the battle has them now (from the player's last request).
func _sync_party() -> void:
	if client != null and client.last_request != null:
		TParty.current().apply_battle_request(client.last_request, built.indices)


func _wait_thread() -> void:
	var waited: int = 0
	while session != null and session.has_thread() and waited < 600:
		await _tree.process_frame
		waited += 1


func _after_battle() -> void:
	var result: String = engine.outcome
	apply_results()
	if result == TBw2WildEngine.OUTCOME_WON or result == TBw2WildEngine.OUTCOME_CAUGHT:
		_play_victory_music()
	match result:
		TBw2WildEngine.OUTCOME_CAUGHT:
			await _take_caught()
			await _leave(CAUGHT)
		TBw2WildEngine.OUTCOME_RAN:
			await _leave(RAN)
		TBw2WildEngine.OUTCOME_LOST:
			if TBw2Nuzlocke.is_wiped_out(TParty.current()):
				await _nuzlocke_wipe()
			elif bool(context.get("can_lose", false)):
				await _lost_allowed()
			else:
				await _black_out()
		_:
			if is_trainer():
				await _trainer_won()
			if is_raid() and await _raid_catch():
				await _take_caught()
				await _leave(CAUGHT)
				return
			await _leave(WON)


## Writes the battle's results to the party: HP, status, PP, held items, experience, EVs, level and
## the moves learned (`BattleMon_WriteToSrc`).
func apply_results() -> void:
	var party: TParty = TParty.current()
	for position: int in mini(built.indices.size(), engine.results.size()):
		var pokemon: TPokemon = party.at(built.indices[position])
		if pokemon == null:
			continue
		var record: Dictionary = engine.results[position]
		if int(record.get("gained", 0)) > 0 or bool(record.get("evs_gained", false)):
			pokemon.level = clampi(int(record.get("level", pokemon.level)), 1, TPokemon.MAX_LEVEL)
			pokemon.experience = int(record.get("experience", pokemon.experience))
			var evs: Dictionary = record.get("evs", {})
			for stat: String in TPokemon.STATS:
				pokemon.evs[stat] = clampi(int(evs.get(stat, pokemon.evs[stat])), 0, TPokemon.MAX_EV)
		for move_id: Variant in record.get("learned", []):
			if not pokemon.knows_move(String(move_id)):
				pokemon.learn_move(String(move_id))
		var ids: Array = record.get("pp_moves", [])
		var pp: Array = record.get("pp", [])
		for i: int in mini(ids.size(), pp.size()):
			var index: int = pokemon.moves.find(String(ids[i]))
			if index >= 0 and index < pokemon.move_pp.size():
				pokemon.move_pp[index] = clampi(int(pp[i]), 0, pokemon.move_max_pp(index))
		pokemon.hp = 0 if bool(record.get("fainted", false)) else clampi(int(record.get("hp", pokemon.hp)), 0, pokemon.max_hp())
		pokemon.status = "" if pokemon.hp == 0 else String(record.get("status", ""))
		if not bool(record.get("item_knocked_off", false)):
			pokemon.item = String(record.get("item", pokemon.item))
	party.changed.emit()


## The caught Pokémon as the player keeps it: the wild one with its HP, status and PP from the
## battle, the Ball, the player as trainer and today's date.
func caught_from_battle() -> TPokemon:
	var data: Dictionary = engine.caught
	var index: int = int(data.get("index", 0))
	if index < 0 or index >= wild.size():
		return null
	var pokemon: TPokemon = wild[index].duplicate_pokemon()
	pokemon.hp = clampi(int(data.get("hp", pokemon.hp)), 0, pokemon.max_hp())
	pokemon.status = String(data.get("status", ""))
	var ids: Array = data.get("pp_moves", [])
	var pp: Array = data.get("pp", [])
	for i: int in mini(ids.size(), pp.size()):
		var move_index: int = pokemon.moves.find(String(ids[i]))
		if move_index >= 0 and move_index < pokemon.move_pp.size():
			pokemon.move_pp[move_index] = clampi(int(pp[i]), 0, pokemon.move_max_pp(move_index))
	pokemon.ball = String(data.get("ball", "pokeball"))
	pokemon.ot_name = player_name()
	pokemon.met_level = pokemon.level
	pokemon.met_date = Time.get_date_string_from_system()
	if map != null and is_instance_valid(map):
		pokemon.met_location = String(map.get_properties().place_name_key)
	match pokemon.ball:
		"healball":
			pokemon.heal()
		"friendball":
			pokemon.friendship = 200
	return pokemon


func _take_caught() -> void:
	caught_pokemon = caught_from_battle()
	if caught_pokemon == null:
		return
	TBw2Pokedex.shared().register_caught(caught_pokemon)
	var party: TParty = TParty.current()
	var must_name: bool = TBw2Nuzlocke.clause(TBw2Nuzlocke.NICKNAMES)
	var ask: String = _text(&"BW2_BATTLE_ASK_NICKNAME", {"pokemon": caught_pokemon.species_name()})
	if must_name:
		ask = _text(&"BW2_NUZLOCKE_NAME_CAUGHT", {"pokemon": caught_pokemon.species_name()})
	scene.presenter.messages.append(ask)
	var given: Variant = null
	if not nickname_answer.is_empty():
		given = nickname_answer
	if interactive and must_name:
		await TMessage.show(_tree, ask)
	if interactive and (must_name or await TMessage.ask(_tree, ask)):
		var input: TGameScreen = TBw2NameInput.ask_nickname(_tree, caught_pokemon)
		if input != null:
			given = await input.closed
		await _tree.process_frame
	if given is String and not String(given).is_empty() and String(given) != caught_pokemon.species_name():
		caught_pokemon.nickname = String(given)
	if party.add(caught_pokemon):
		caught_box = -1
		party.changed.emit()
		return
	var boxes: TPokemonBoxes = TPokemonBoxes.shared()
	caught_box = boxes.deposit(caught_pokemon)
	if caught_box >= 0:
		var told: String = _text(&"BW2_BATTLE_SENT_TO_BOX", {"pokemon": caught_pokemon.display_name(), "box": boxes.box_name(caught_box)})
		scene.presenter.messages.append(told)
		if interactive:
			await TMessage.show(_tree, told)


## A beaten raid's foe may be caught, as in Sword and Shield's Max Raid Battles (no Ball is thrown
## during the battle: `ball_refusal`): it comes back at its usual size, the player is asked
## (`BW2_BATTLE_RAID_ASK_CATCH`), picks a Ball from the battle's bag and throws it once. The chance
## is B2W2's capture (`TBw2Capture.attempt`) with the foe at 1 HP and no status; if it breaks free
## it is gone (`BW2_BATTLE_RAID_GONE`). Legendary and mythical Pokémon are caught for sure
## (`raid_sure_catch_tags`). True when it was caught (`engine.caught` then holds it).
func _raid_catch() -> bool:
	if wild.is_empty() or (TParty.current().is_full() and TPokemonBoxes.shared().is_full()):
		return false
	var pokemon: TPokemon = wild[0]
	var shown_name: String = pokemon.species_name()
	var slot: TBattleSlot = scene.slot_for("p2a")
	_raid_comes_back(slot)
	var ask: String = _text(&"BW2_BATTLE_RAID_ASK_CATCH", {"pokemon": shown_name})
	scene.presenter.messages.append(ask)
	var ball: String = raid_ball_answer
	if interactive:
		ball = ""
		if await TMessage.ask(_tree, ask):
			ball = await scene.choose_bag_item(TBattleBagMenu.POCKETS.find(TBattleBagMenu.BALLS))
	var bag: TBag = TBag.current()
	if ball.is_empty() or not bag.has(StringName(ball)):
		return false
	bag.remove(StringName(ball))
	var context_now: Dictionary = engine_context()
	var caught_species: Array = context_now.get("caught_species", [])
	var target: Dictionary = {"ball": ball, "species": pokemon.species, "max_hp": pokemon.max_hp(), "hp": 1,
		"status": "", "level": pokemon.level, "types": pokemon.types(), "turn": maxi(0, scene.presenter.state.turn - 1),
		"already_caught": caught_species.has(BattleUtils.to_id(pokemon.species)), "dex_caught": int(context_now.get("dex_caught", 0)),
		"night": bool(context_now.get("night", false))}
	var result: Dictionary = TBw2Capture.attempt(target, func(top: int) -> int: return randi() % maxi(1, top))
	if raid_sure_catch(pokemon.species):
		result = {"caught": true, "shakes": TBw2Capture.MAX_SHAKES, "critical": false}
	var is_caught: bool = bool(result["caught"])
	await _say(&"BW2_BATTLE_USED_ITEM", {"player": player_name(), "item": _item_name(ball)})
	if slot != null and scene.presenter.speed > 0.0:
		await scene.presenter.effects.throw_ball(slot, int(result["shakes"]), is_caught, ball)
	if not is_caught:
		await _say(&"BW2_BATTLE_BALL_BROKE_FREE")
		if slot != null and slot.sprite != null:
			slot.sprite.visible = false
		await _say(&"BW2_BATTLE_RAID_GONE", {"pokemon": shown_name})
		return false
	await _say(&"BW2_BATTLE_GOTCHA", {"pokemon": shown_name})
	engine.caught = {"index": 0, "ball": ball, "hp": 1, "status": ""}
	raid_caught = true
	return true


## Whether a beaten raid's `species` is caught for sure (`raid_sure_catch_tags`).
func raid_sure_catch(species: String) -> bool:
	var data: BattleSpecies = BattleDex.get_species(species)
	if data == null:
		return false
	for tag: String in data.tags:
		if raid_sure_catch_tags.has(tag):
			return true
	return false


## The beaten raid's foe stands again at its usual size, for the Ball (its slot let it go when it
## fainted: it is taken back from the battle's state), with no HP box.
func _raid_comes_back(slot: TBattleSlot) -> void:
	if slot != null and slot.mon == null:
		slot.mon = scene.presenter.state.active.get("p2a")
	if slot == null or slot.mon == null or slot.sprite == null:
		return
	slot.giant = false
	slot.size_factor = 1.0
	slot.body_tint = Color.WHITE
	slot.form_species = ""
	var sheet: TSpeciesSheet = scene.sheet_for(slot.mon, false)
	slot.show_mon(slot.mon, sheet, scene.tint_for(slot.mon, sheet.texture if sheet != null else null))
	slot.reset_sprite()
	slot.sprite.visible = true
	slot.sprite.modulate.a = 1.0
	if slot.hp_box != null:
		slot.hp_box.visible = false


## `BattleClient_ExitWildBattleLose` then `EventBattleLose`: out of Pokémon, the money dropped, the
## blackout; the screen goes black, the party is healed and the player wakes at the last heal point.
func _black_out() -> void:
	var name: String = player_name()
	var bag: TBag = TBag.current()
	var highest: int = 1
	for pokemon: TPokemon in TParty.current().members:
		highest = maxi(highest, pokemon.level)
	money_lost = lost_money(badge_count(), highest, bag.money)
	await _say(&"BW2_BATTLE_OUT_OF_POKEMON", {"player": name})
	if money_lost > 0:
		bag.spend(money_lost)
		await _say(&"BW2_BATTLE_DROPPED_MONEY", {"player": name, "money": money_lost})
	await _say(&"BW2_BATTLE_BLACKED_OUT", {"player": name})
	await screen.fade_to(1.0)
	TParty.current().heal_all()
	if _wipe_kept:
		TBw2Nuzlocke.after_wipe(true)
	TParty.current().changed.emit()
	var told: String = _text(&"BW2_BATTLE_SCURRIED", {"player": name})
	scene.presenter.messages.append(told)
	if interactive:
		await TMessage.show(_tree, told)
	var warped: bool = await _warp_to_heal_point()
	if warped:
		_music_before = null
		if TMapMusic.current() == default_music or TMapMusic.current() == victory_music or TMapMusic.current() == context.get("music"):
			TMapMusic.stop()
	await _leave(BLACKED_OUT, false)


## The whole party fell under the Nuzlocke (`TBw2Nuzlocke.is_wiped_out`): "Every Pokémon of X has
## fallen...", then the player is asked whether to keep the rules (`keep_rules_answer` without a
## player). Kept, the run goes on; dropped, the mode is turned off ("The Nuzlocke rules are off.").
## The randomizer stays either way. Then the blackout of a normal game.
func _nuzlocke_wipe() -> void:
	var name: String = player_name()
	await _say(&"BW2_NUZLOCKE_MSG_WIPED_OUT", {"player": name})
	var ask: String = _text(&"BW2_NUZLOCKE_ASK_KEEP_RULES")
	scene.presenter.messages.append(ask)
	var keep: bool = keep_rules_answer
	if interactive:
		keep = await TMessage.ask(_tree, ask)
	if not keep:
		TBw2Nuzlocke.after_wipe(false)
	_wipe_kept = keep
	await _say(&"BW2_NUZLOCKE_MSG_RULES_KEPT" if keep else &"BW2_NUZLOCKE_MSG_RULES_OFF", {"player": name})
	await _black_out()


## A battle that may be lost (`can_lose`): "X lost the battle", the party healed, back where it was.
func _lost_allowed() -> void:
	await _say(&"BW2_BATTLE_LOST_ALLOWED", {"player": player_name()})
	TParty.current().heal_all()
	TParty.current().changed.emit()
	await _leave(LOST)


## Takes the player to the heal point (or back to the battle's place); true when the scene changed.
func _warp_to_heal_point() -> bool:
	var path: String = TBw2HealPoint.map_path()
	var cell: Vector2i = TBw2HealPoint.cell()
	var facing: int = TBw2HealPoint.facing()
	if not path.is_empty() and cell.x < 0:
		var point: Array = TBw2HealPoint.map_point(path)
		cell = point[0]
		facing = point[1]
		if cell.x < 0:
			path = ""
	if path.is_empty() or not ResourceLoader.exists(path):
		if map == null or not is_instance_valid(map) or player == null or player.actor == null:
			return false
		path = map.scene_path()
		cell = player.actor.cell
		facing = player.actor.facing
	if not TMapTravel.change_scenes:
		map = null
		return false
	TMapTravel.connection = {"map": path, "cell": cell, "facing": facing}
	map = null
	_tree.change_scene_to_file(path)
	await _tree.process_frame
	await _tree.process_frame
	return true


## Fades out, closes the screen, gives back the field and ends.
func _leave(result: StringName, fade_out: bool = true) -> void:
	if scene != null and is_instance_valid(scene):
		messages = scene.presenter.messages.duplicate()
	if screen != null and is_instance_valid(screen):
		if fade_out:
			await screen.fade_to(1.0)
		if scene != null and scene.presenter != null:
			scene.presenter.effects.clear_ball()
		screen.close()
	screen = null
	scene = null
	if result == WON or result == CAUGHT:
		await _evolve_grown()
	_restore_field()
	if session != null:
		session.close()
	end(result)


## After a battle won or a capture, each party member that grew a level in it and can evolve by
## level now goes through the evolution scene, one after another (as B2W2, before the field).
func _evolve_grown() -> void:
	if _tree == null or not evolve_after:
		return
	for member: TPokemon in TParty.current().members:
		if not _levels_before.has(member) or member.level <= int(_levels_before[member]) or member.is_fainted():
			continue
		var target: String = TBw2Evolution.by_level(member)
		if not target.is_empty():
			await TBw2EvolutionScreen.play(_tree, member, target)


func _restore_field() -> void:
	if map != null and is_instance_valid(map):
		map.auto_tick = _map_ticked
	_music_started = false
	_field_music = null
	if _music_before != null and _tree != null:
		TMapMusic.play(_tree, _music_before)
	elif _tree != null and map != null and is_instance_valid(map) and map.get_properties().resolve_music() != null:
		TMapMusic.play_for(map)
	else:
		TMapMusic.stop()


func end(result: StringName) -> void:
	if _ended:
		return
	_ended = true
	outcome = result
	last_outcome = result
	if active == self:
		active = null
	TBw2BattleEvents.events().battle_ended.emit(self, result)
	finished.emit(result)
