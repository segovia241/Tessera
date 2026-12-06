class_name TBw2WildEngine
extends TShowdownEngine
## Showdown's simulator for a wild battle of Black 2 / White 2: the player's party enters with its
## current HP, status and PP, the wild Pokémon have their moves' PP without PP Ups (as B2W2 gives
## wild and trainer Pokémon), and what Showdown does not have is played here, on the battle's own
## random numbers so a battle replays from its setup and inputs:
##
## - Player choices (side "p1") that Showdown does not know: `run`, `ball <item id>` and
##   `item <item id> <member>` (a medicine on a member, 1 for the first of the team as it started).
##   In a double battle they take one slot's part ("run, move 1 2"); that slot then passes.
## - Running (`TBw2Escape`), throwing a Ball (`TBw2Capture`) and medicines are written to the log
##   as `|-bw2run|<ident>|escaped or failed|[item or ability]`, `|-bw2ball|<target>|<ball>|<shakes>|
##   <1 caught>|<1 critical>` and `|-bw2item|<player>|<item>` then `|-bw2healed|<ident>|<hp>/<max>`,
##   `|-bw2cured|<ident>|<status>` or `|-bw2revived|<ident>|<hp>/<max>`. A failed run or Ball, or a
##   medicine, spends the turn (the slot passes) and the wild Pokémon acts.
## - When a wild Pokémon faints, the experience (`TBw2Experience`) of each member that faced it is
##   written after its `|faint|`: `|-bw2exp|<ident>|<amount>|<1 boosted>|<experience before>|<level
##   start>|<next level>`, `|-bw2level|<ident>|<level>|<hp>/<max>|<level start>|<next level>|
##   <experience now>` per level (the stats in the simulator grow; the last three let the experience
##   bar fill), `|-bw2learn|<ident>|<move>` for a move
##   learned in an empty slot and `|-bw2nolearn|<ident>|<move>` when four are known. A member's
##   `exp_limit` (the level cap's, `TBw2LevelCap`) cuts its share; a member at the cap gets no line
##   and no experience, only the effort values.
## - A caught Pokémon or an escape ends the battle (`|win|` of the player, `|tie|`).
##
## Options (`TBattleSetup.options`, key "wild"): `party` (per member of the player's team, in team
## order: `hp`, `status`, `pp`, `max_pp`, `level`, `experience`, `exp_table` (experience for levels
## 0..100), `learnset` (level as text to move ids), `item`, `evs`, `traded`, `foreign`, `pokerus`),
## `foes` (per wild Pokémon: `hp`, `status`), `items` (medicine id to its effect parameters) and
## `context` (`can_run`, `dark_grass`, `fishing`, `dark_place`, `night`, `dex_caught`,
## `caught_species`, `capture_exp`: a caught Pokémon gives its experience as a fainted one does,
## which B2W2 does not; `dynamax` and `terastal`: the battle allows Dynamax and Terastallization,
## both off unless given; `raid`: the wild Pokémon is Dynamaxed when it comes out and stays so, see
## `RAID_TURNS`); `battle_weather` and `battle_terrain`: Showdown ids of a weather and a terrain the
## battle starts with and keeps (the map's weather, `TBw2WildBattle.field_of`)). After the end,
## `outcome`, `caught` and `results` say what happened.
##
## The map's weather and terrain follow La Base de Sky (`pbPrepareBattle`, `defaultWeather`,
## `defaultTerrain`): announced after the Pokémon come out and before their abilities, they never
## end, and as Sky's `DEFAULT_WEATHER_AND_TERRAIN_CANNOT_BE_REPLACED` (generation 9) a move or an
## ability cannot replace them (it fails), except the primal weathers; when one of those ends the
## map's weather comes back.
##
## A raid is Sword / Shield's Max Raid Battle for one player (Showdown has no raid rules): an
## ordinary wild battle whose foe gets the `dynamax` volatile (Showdown's own: more HP by
## `dynamaxLevel`, Max Moves, no flinching) before turn 1, with a Gigantamax form when the set says
## so and the species has one, plus, as Sword / Shield:
##
## - Barrier (`raid_shield_at`, `raid_shields`): when the foe's HP falls to one of the fractions
##   (the hit that gets there stops at it), a barrier of `raid_shields` segments goes up, written
##   `|-bw2raidshield|<ident>|<segments>`. While it is up a move's damage is multiplied by
##   `raid_shield_damage` and each hit breaks one segment (a Max Move two), written after its
##   damage as `|-bw2raidbreak|<ident>|<segments left>`; when the last one breaks the foe's Defense
##   and Special Defense fall two stages each.
## - The foe acts once a turn when the raid is fought alone and twice when a team fights it
##   (`raid_actions_for` the context's `raid_players`, 1 by default; `raid_actions` overrides it):
##   the extra actions are damaging moves of its own (Max Moves while Dynamaxed) chosen at random,
##   used before the end of the turn, written `|-bw2raidagain|<ident>` before each. Raids fought by
##   a team (players together, as the multiplayer follow) do not exist yet; this is their rule.
##
## Not kept: several players, the timer of ten turns, the foe's other extra actions (cancelling
## stat changes) and its immunity to status while the barrier is up.
@warning_ignore_start("integer_division")

const PLAYER: String = "p1"
const WILD: String = "p2"
const OUTCOME_WON: String = "won"
const OUTCOME_RAN: String = "ran"
const OUTCOME_CAUGHT: String = "caught"
const OUTCOME_LOST: String = "lost"
const RUN_CHOICE: String = "run"
const BALL_CHOICE: String = "ball"
const ITEM_CHOICE: String = "item"
const EVENT_RUN: String = "-bw2run"
const EVENT_BALL: String = "-bw2ball"
const EVENT_ITEM: String = "-bw2item"
const EVENT_HEALED: String = "-bw2healed"
const EVENT_CURED: String = "-bw2cured"
const EVENT_REVIVED: String = "-bw2revived"
const EVENT_EXP: String = "-bw2exp"
const EVENT_LEVEL: String = "-bw2level"
const EVENT_LEARN: String = "-bw2learn"
const EVENT_NO_LEARN: String = "-bw2nolearn"
const REJECT_NO_RUN: String = "BW2_BATTLE_NO_RUNNING"
const REJECT_TRAPPED: String = "BW2_BATTLE_CANT_ESCAPE"
const REJECT_TWO_TARGETS: String = "BW2_BATTLE_BALL_TWO_TARGETS"
const REJECT_HIDDEN: String = "BW2_BATTLE_BALL_HIDDEN"
const REJECT_NO_EFFECT: String = "BW2BAG_MSG_NO_EFFECT"
const REJECT_INVALID: String = "BATTLE_REJECT_MALFORMED"
const REJECT_RAID: String = "BW2_BATTLE_BALL_RAID"
const RULES: PackedStringArray = ["!Team Preview", "Terastal Clause"]
## The rule that forbids Terastallization; left out with the context's `terastal`.
const TERA_RULE: String = "Terastal Clause"
const MAX_MOVES: int = 4
## The turns a raid's Dynamax lasts (Showdown counts 3 down at the end of each turn).
const RAID_TURNS: int = 1000000
const EVENT_RAID_SHIELD: String = "-bw2raidshield"
const EVENT_RAID_BREAK: String = "-bw2raidbreak"
const EVENT_RAID_AGAIN: String = "-bw2raidagain"
## A raid's defaults (the context's `raid_shields`, `raid_shield_at` and `raid_shield_damage`).
const RAID_SHIELDS: int = 3
const RAID_SHIELD_AT: Array[float] = [0.5]
const RAID_SHIELD_DAMAGE: float = 0.25
## The foe's actions a turn in a raid fought alone and in one fought by a team (`raid_actions_for`).
const RAID_ACTIONS_SOLO: int = 1
const RAID_ACTIONS_TEAM: int = 2
## The stages the foe's Defense and Special Defense fall when its barrier breaks.
const RAID_BREAK_DROP: int = -2
## The weathers that may replace the map's (Sky's `primal_weathers`).
const PRIMAL_WEATHERS: PackedStringArray = ["desolateland", "primordialsea", "deltastream"]
const MAX_LEVEL: int = 100
const MAX_EV: int = 252
const MAX_EV_TOTAL: int = 510
const AMOUNT_FULL: int = 255
const AMOUNT_HALF: int = 254
const AMOUNT_QUARTER: int = 253
const STATUS_HEALS: Dictionary[String, PackedStringArray] = {
	"sleep_heal": ["slp"],
	"poison_heal": ["psn", "tox"],
	"burn_heal": ["brn"],
	"freeze_heal": ["frz"],
	"paralysis_heal": ["par"],
}

## How the battle ended: `OUTCOME_WON`, `OUTCOME_RAN`, `OUTCOME_CAUGHT`, `OUTCOME_LOST`, "" while it runs.
var outcome: String = ""
## The caught Pokémon: `index` (in the wild team), `hp`, `status`, `pp`, `ball`; empty when none.
var caught: Dictionary = {}
## Per member of the player's team at the end: `hp`, `status`, `fainted`, `pp`, `item`, `level`,
## `experience`, `evs`, `moves`, `learned`, `gained`.
var results: Array[Dictionary] = []
## Failed escapes so far (`flow->escapeAttempts`).
var escape_attempts: int = 0

var _party: Array = []
var _foes: Array = []
var _items: Dictionary = {}
var _context: Dictionary = {}
var _player_team: Array = []
var _wild_team: Array = []
var _faced: Dictionary[int, Dictionary] = {}
var _awarded: Dictionary[int, bool] = {}
var _passing: bool = false
var _default_weather: String = ""
var _default_terrain: String = ""
var _first_action: bool = false
var _raid: bool = false
## The HP (of the foe's) where the barriers still to come go up, highest first.
var _shield_hp: Array[int] = []
var _shield_left: int = 0
var _shield_hits: int = 0


func start(battle_format: String, teams: Dictionary[String, String], seed_text: String = "", options: Dictionary = {}) -> void:
	var wild: Dictionary = options.get("wild", {})
	_party = wild.get("party", [])
	_foes = wild.get("foes", [])
	_items = wild.get("items", {})
	_context = wild.get("context", {})
	outcome = ""
	caught = {}
	results.clear()
	escape_attempts = 0
	_faced.clear()
	_awarded.clear()
	for member: Variant in _party:
		results.append((member as Dictionary).duplicate(true) if member is Dictionary else {})
	var adjusted: Dictionary = options.duplicate(true)
	var rules: PackedStringArray = PackedStringArray(adjusted.get("rules", PackedStringArray()))
	for rule: String in RULES:
		if rule == TERA_RULE and bool(_context.get("terastal", false)):
			continue
		if not rules.has(rule):
			rules.append(rule)
	adjusted["rules"] = rules
	adjusted["dynamax"] = bool(_context.get("dynamax", false))
	adjusted.erase("wild")
	super.start(battle_format, teams, seed_text, adjusted)


func choose(side: String, choice: String) -> void:
	var index: int = custom_part(choice) if side == PLAYER else -1
	if index < 0:
		super.choose(side, choice)
		return
	_lock.lock()
	if not is_ended and _stream != null and _stream.battle != null:
		_play_custom(choice, index)
	_lock.unlock()


## The part (0-based, parts split by ",") of `choice` that is a wild battle action, or -1.
static func custom_part(choice: String) -> int:
	var parts: PackedStringArray = choice.split(",")
	for i: int in parts.size():
		var part: String = parts[i].strip_edges()
		if part == RUN_CHOICE or part.begins_with(BALL_CHOICE + " ") or part.begins_with(ITEM_CHOICE + " "):
			return i
	return -1


func _run() -> void:
	if _running or _stream == null:
		return
	_running = true
	while not _queue.is_empty() and _stream != null:
		var input: String = _queue.pop_front()
		if input.begins_with(">player p2 ") and _stream.battle != null:
			_stream.battle._dyn["start"] = _hold_start
		_stream.write(input)
		if _stream == null:
			break
		if input.begins_with(">start ") and _stream.battle != null:
			if not _exact_hp:
				_stream.battle.reportExactHP = false
			_stream.battle._dyn["calculatePP"] = _base_pp
		if input.begins_with(">player p2 ") and _stream.battle != null:
			_apply_options()
			_begin()
	_running = false
	if is_ended:
		_queue.clear()
		_close()


func _hold_start() -> Variant:
	return null


## B2W2 gives wild and trainer Pokémon their moves' own PP (no PP Ups).
func _base_pp(move: Variant, _pp_ups: Variant = null) -> Variant:
	return JS.getp(move, "pp")


func _begin() -> void:
	var battle: PSBattle = _stream.battle
	battle._dyn.erase("start")
	var player: PSSide = battle.getSide(PLAYER)
	var wild: PSSide = battle.getSide(WILD)
	_player_team = Array(player.pokemon).duplicate()
	_wild_team = Array(wild.pokemon).duplicate()
	for i: int in mini(_player_team.size(), _party.size()):
		_apply_state(_player_team[i] as PSPokemon, _party[i] as Dictionary, true)
	for i: int in mini(_wild_team.size(), _foes.size()):
		_apply_state(_wild_team[i] as PSPokemon, _foes[i] as Dictionary, false)
	_raid = bool(_context.get("raid", false))
	_shield_hp.clear()
	_shield_left = 0
	_shield_hits = 0
	if _raid:
		battle._dyn["endTurn"] = _raid_begin
		battle.actions._dyn["getDamage"] = _raid_damage
		battle._dyn["spreadDamage"] = _raid_spread_damage
	_default_weather = str(_context.get("battle_weather", ""))
	_default_terrain = str(_context.get("battle_terrain", ""))
	_first_action = not _default_weather.is_empty() or not _default_terrain.is_empty()
	if _first_action or _raid:
		battle._dyn["runAction"] = _run_action
	battle.start()
	_note_faced()
	battle.sendUpdates()


## Every action of the battle: a raid's foe acts again before the end of the turn, and after the
## first action (the Pokémon coming out) the map's weather and terrain begin.
func _run_action(action: Variant) -> Variant:
	var battle: PSBattle = _stream.battle
	battle._dyn.erase("runAction")
	if _raid and JS.seq(JS.getp(action, "choice"), "residual"):
		_raid_act_again()
		if JS.truthy(battle.ended):
			return true
	var result: Variant = battle.runAction(action)
	if _first_action:
		_first_action = false
		_begin_default_field()
	if _first_action or _raid:
		battle._dyn["runAction"] = _run_action
	return result


## The map's weather and terrain, after the Pokémon came out and before their abilities (their
## `runSwitch` actions come next).
func _begin_default_field() -> void:
	var field: PSField = _stream.battle.field
	if not _default_weather.is_empty():
		_start_default_weather()
		field._dyn["setWeather"] = _set_weather
		field._dyn["clearWeather"] = _clear_weather
	if not _default_terrain.is_empty():
		_start_default_terrain()
		field._dyn["setTerrain"] = _set_terrain
		field._dyn["clearTerrain"] = _clear_terrain


func _field_source() -> PSPokemon:
	for side_id: String in [PLAYER, WILD]:
		for mon: Variant in (_stream.battle.getSide(side_id) as PSSide).active:
			if mon != null and not JS.truthy((mon as PSPokemon).fainted):
				return mon as PSPokemon
	return null


func _start_default_weather() -> void:
	var field: PSField = _stream.battle.field
	var source: PSPokemon = _field_source()
	if source == null:
		return
	field._dyn.erase("setWeather")
	if JS.truthy(field.setWeather(_default_weather, source)) and JS.seq(field.weather, _default_weather):
		JS.setp(field.weatherState, "duration", 0)
	field._dyn["setWeather"] = _set_weather


func _start_default_terrain() -> void:
	var field: PSField = _stream.battle.field
	var source: PSPokemon = _field_source()
	if source == null:
		return
	field._dyn.erase("setTerrain")
	if JS.truthy(field.setTerrain(_default_terrain, source)) and JS.seq(field.terrain, _default_terrain):
		JS.setp(field.terrainState, "duration", 0)
	field._dyn["setTerrain"] = _set_terrain


func _set_weather(status: Variant = null, source: Variant = null, source_effect: Variant = null) -> Variant:
	var field: PSField = _stream.battle.field
	var id: String = str(JS.getp(_stream.battle.dex.conditions.get_(status), "id"))
	if id != _default_weather and not PRIMAL_WEATHERS.has(id):
		return false
	field._dyn.erase("setWeather")
	var result: Variant = field.setWeather(status, source, source_effect)
	field._dyn["setWeather"] = _set_weather
	return result


func _clear_weather() -> Variant:
	var field: PSField = _stream.battle.field
	field._dyn.erase("clearWeather")
	var result: Variant = field.clearWeather()
	field._dyn["clearWeather"] = _clear_weather
	if JS.truthy(result) and not JS.truthy(field.weather):
		_start_default_weather()
	return result


func _set_terrain(status: Variant = null, source: Variant = null, source_effect: Variant = null) -> Variant:
	var field: PSField = _stream.battle.field
	var id: String = str(JS.getp(_stream.battle.dex.conditions.get_(status), "id"))
	if id != _default_terrain:
		return false
	field._dyn.erase("setTerrain")
	var result: Variant = field.setTerrain(status, source, source_effect)
	field._dyn["setTerrain"] = _set_terrain
	return result


func _clear_terrain() -> Variant:
	var field: PSField = _stream.battle.field
	field._dyn.erase("clearTerrain")
	var result: Variant = field.clearTerrain()
	field._dyn["clearTerrain"] = _clear_terrain
	if JS.truthy(result) and not JS.truthy(field.terrain):
		_start_default_terrain()
	return result


## Before the first turn begins (after the Pokémon came out): the wild ones Dynamax for the raid.
func _raid_begin() -> Variant:
	var battle: PSBattle = _stream.battle
	battle._dyn.erase("endTurn")
	for mon: Variant in (battle.getSide(WILD) as PSSide).active:
		var foe: PSPokemon = mon as PSPokemon
		if foe == null or JS.truthy(foe.fainted):
			continue
		foe.addVolatile("dynamax")
		var state: Variant = JS.getp(foe.volatiles, "dynamax")
		if state != null:
			JS.setp(state, "turns", RAID_TURNS)
		var max_hp: int = int(foe.maxhp)
		var fractions: Array = _context.get("raid_shield_at", RAID_SHIELD_AT)
		for fraction: Variant in fractions:
			_shield_hp.append(maxi(1, int(floor(max_hp * float(fraction)))))
		_shield_hp.sort()
		_shield_hp.reverse()
	return battle.endTurn()


func _raid_foe() -> PSPokemon:
	for mon: Variant in (_stream.battle.getSide(WILD) as PSSide).active:
		if mon != null and not JS.truthy((mon as PSPokemon).fainted):
			return mon as PSPokemon
	return null


## A move's damage on a raid's foe: cut while its barrier is up, never to fainting (and the hit
## noted, to break a segment after the damage), or stopped at the next barrier's HP.
func _raid_damage(source: Variant = null, target: Variant = null, move: Variant = null, suppress: Variant = null) -> Variant:
	var actions: PSBattleActions = _stream.battle.actions
	actions._dyn.erase("getDamage")
	var result: Variant = actions.getDamage(source, target, move, suppress)
	actions._dyn["getDamage"] = _raid_damage
	if JS.type_of(result) != "number" or not (target is PSPokemon) or (target as PSPokemon).side.id != WILD:
		return result
	var foe: PSPokemon = target as PSPokemon
	var amount: int = int(result)
	if _shield_left > 0:
		_shield_hits += 2 if JS.truthy(JS.getp(move, "isMax")) else 1
		var cut: int = maxi(1, int(floor(amount * float(_context.get("raid_shield_damage", RAID_SHIELD_DAMAGE)))))
		return mini(cut, maxi(0, int(foe.hp) - 1))
	if not _shield_hp.is_empty() and int(foe.hp) > _shield_hp[0]:
		return mini(amount, int(foe.hp) - _shield_hp[0])
	return result


## After damage: the raid foe's barrier loses the segments its hits broke (and falls with its
## defences when none are left), or goes up when its HP reached the next barrier's.
func _raid_spread_damage(damage: Variant = null, targets: Variant = null, source: Variant = null, effect: Variant = null, instafaint: Variant = null) -> Variant:
	var battle: PSBattle = _stream.battle
	battle._dyn.erase("spreadDamage")
	var result: Variant = battle.spreadDamage(damage, targets, source, effect, instafaint)
	battle._dyn["spreadDamage"] = _raid_spread_damage
	var foe: PSPokemon = _raid_foe()
	if foe == null:
		_shield_hits = 0
		return result
	if _shield_hits > 0 and _shield_left > 0:
		_shield_left = maxi(0, _shield_left - _shield_hits)
		battle.add(EVENT_RAID_BREAK, String(foe.toString()), _shield_left)
		if _shield_left == 0:
			battle.boost({"def": RAID_BREAK_DROP, "spd": RAID_BREAK_DROP}, foe, foe)
	_shield_hits = 0
	if _shield_left == 0 and not _shield_hp.is_empty() and int(foe.hp) <= _shield_hp[0]:
		while not _shield_hp.is_empty() and int(foe.hp) <= _shield_hp[0]:
			_shield_hp.pop_front()
		_shield_left = maxi(1, int(_context.get("raid_shields", RAID_SHIELDS)))
		battle.add(EVENT_RAID_SHIELD, String(foe.toString()), _shield_left)
	return result


## The actions a raid's foe takes a turn against `players` players on the other side: one alone,
## two against a team.
static func raid_actions_for(players: int) -> int:
	return RAID_ACTIONS_SOLO if players <= 1 else RAID_ACTIONS_TEAM


## A raid's foe uses its actions a turn (see `raid_actions_for`) - 1 more moves of its own this turn, chosen at random among its
## damaging ones with PP left (Max Moves while it is Dynamaxed), each run as a move action of the turn (its
## fainted Pokémon handled as after any move).
func _raid_act_again() -> void:
	var battle: PSBattle = _stream.battle
	var actions: int = int(_context["raid_actions"]) if _context.has("raid_actions") else raid_actions_for(int(_context.get("raid_players", 1)))
	for i: int in maxi(0, actions - 1):
		var foe: PSPokemon = _raid_foe()
		if foe == null or not JS.truthy(foe.isActive) or not JS.truthy((battle.getSide(PLAYER) as PSSide).pokemonLeft):
			return
		var standing: bool = false
		for mon: Variant in (battle.getSide(PLAYER) as PSSide).active:
			standing = standing or (mon != null and not JS.truthy((mon as PSPokemon).fainted))
		if not standing:
			return
		var usable: Array = []
		for move_slot: Variant in foe.moveSlots:
			var known: Variant = battle.dex.moves.get_(JS.getp(move_slot, "id"))
			if int(JS.getp(move_slot, "pp")) > 0 and not JS.truthy(JS.getp(move_slot, "disabled")) and str(JS.getp(known, "category")) != "Status":
				usable.append(JS.getp(move_slot, "id"))
		if usable.is_empty():
			return
		var move_id: Variant = battle.sample(usable)
		var action: Dictionary = {"choice": "move", "pokemon": foe, "move": move_id, "targetLoc": 0}
		if JS.getp(foe.volatiles, "dynamax") != null:
			var max_move: Variant = battle.actions.getMaxMove(move_id, foe)
			if max_move != null:
				action["maxMove"] = JS.getp(max_move, "id")
		battle.add(EVENT_RAID_AGAIN, String(foe.toString()))
		battle.runAction(action)
		if JS.truthy(battle.ended):
			return


func _apply_state(mon: PSPokemon, state: Dictionary, own_pp: bool) -> void:
	if state.has("hp"):
		var hp: int = clampi(int(state["hp"]), 0, int(mon.maxhp))
		mon.hp = hp
		if hp == 0:
			mon.fainted = true
			mon.status = "fnt"
			mon.side.pokemonLeft = int(mon.side.pokemonLeft) - 1
			return
	var status: String = String(state.get("status", ""))
	if not status.is_empty():
		mon.status = status
		var effect_state: Variant = _stream.battle.initEffectState({"id": status, "target": mon})
		if status == "slp":
			var turns: int = int(_stream.battle.random(1, 4))
			JS.setp(effect_state, "startTime", turns)
			JS.setp(effect_state, "time", turns)
		elif status == "tox":
			JS.setp(effect_state, "stage", 0)
		mon.statusState = effect_state
	if not own_pp:
		return
	var pp: Array = state.get("pp", [])
	var max_pp: Array = state.get("max_pp", [])
	var slots: Array = mon.baseMoveSlots
	for i: int in slots.size():
		var slot: Variant = slots[i]
		if i < max_pp.size() and int(max_pp[i]) > 0:
			JS.setp(slot, "maxpp", int(max_pp[i]))
		if i < pp.size():
			JS.setp(slot, "pp", clampi(int(pp[i]), 0, int(JS.getp(slot, "maxpp"))))


## Plays the wild battle actions of a choice (run, a Ball, an item), one for each of the player's
## Pokémon that chose one, and passes their turns to the simulator.
func _play_custom(choice: String, index: int) -> void:
	var request_now: TBattleRequest = requests.get(PLAYER)
	if request_now == null or request_now.kind != TBattleRequest.Kind.MOVE:
		choice_rejected.emit(PLAYER, REJECT_INVALID)
		return
	var parts: PackedStringArray = choice.split(",")
	for i: int in parts.size():
		parts[i] = parts[i].strip_edges()
	var battle: PSBattle = _stream.battle
	var player: PSSide = battle.getSide(PLAYER)
	var at: int = index
	while at >= 0:
		var action: PackedStringArray = parts[at].split(" ", false)
		var user: PSPokemon = player.active[at] if at < player.active.size() else null
		if user == null:
			choice_rejected.emit(PLAYER, REJECT_INVALID)
			return
		var ended_now: bool = false
		match action[0]:
			RUN_CHOICE:
				var refusal: String = _run_refusal(user)
				if not refusal.is_empty():
					choice_rejected.emit(PLAYER, refusal)
					return
				ended_now = _run_away(user)
			BALL_CHOICE:
				var target: PSPokemon = capture_target()
				var refusal: String = _ball_refusal(target)
				if not refusal.is_empty() or action.size() < 2:
					choice_rejected.emit(PLAYER, refusal if not refusal.is_empty() else REJECT_INVALID)
					return
				ended_now = _throw_ball(target, action[1])
			ITEM_CHOICE:
				if action.size() < 3 or not _items.has(action[1]) or not action[2].is_valid_int():
					choice_rejected.emit(PLAYER, REJECT_INVALID)
					return
				var position: int = int(action[2]) - 1
				if position < 0 or position >= _player_team.size():
					choice_rejected.emit(PLAYER, REJECT_INVALID)
					return
				var params: Dictionary = _items.get(action[1], {})
				var done: bool = _use_battle_item(user, action[1]) if TBw2Items.is_battle_item(params) else _use_medicine(_player_team[position] as PSPokemon, action[1])
				if not done:
					choice_rejected.emit(PLAYER, REJECT_NO_EFFECT)
					return
		if ended_now:
			battle.sendUpdates()
			if is_ended:
				_queue.clear()
				_close()
			return
		parts[at] = "pass"
		at = custom_part(", ".join(parts))
	_passing = true
	player._dyn["choosePass"] = _pass_anyway
	_queue.append(">%s %s" % [PLAYER, ", ".join(parts)])
	_run()
	_passing = false
	if _stream != null and _stream.battle != null:
		(_stream.battle.getSide(PLAYER) as PSSide)._dyn.erase("choosePass")


func _pass_anyway() -> Variant:
	var side: PSSide = _stream.battle.getSide(PLAYER)
	var actions: Variant = JS.getp(side.choice, "actions")
	(actions as Array).append({"choice": "pass"})
	return true


func _run_refusal(user: PSPokemon) -> String:
	if not bool(_context.get("can_run", true)):
		return REJECT_NO_RUN
	if not TBw2Escape.sure(_item_of(user), _ability_of(user)).is_empty():
		return ""
	if JS.truthy(user.trapped):
		return REJECT_TRAPPED
	return ""


func _run_away(user: PSPokemon) -> bool:
	var battle: PSBattle = _stream.battle
	var sure: String = TBw2Escape.sure(_item_of(user), _ability_of(user))
	var escaped: bool = not sure.is_empty()
	if not escaped:
		var foes: Array = (battle.getSide(WILD) as PSSide).active
		var foe: PSPokemon = foes[0] as PSPokemon if not foes.is_empty() else null
		var foe_speed: int = int(JS.getp(foe.storedStats, "spe")) if foe != null else 0
		escaped = TBw2Escape.roll(int(JS.getp(user.storedStats, "spe")), foe_speed, escape_attempts, _random)
	var ident: String = String(user.toString())
	if not escaped:
		escape_attempts = mini(escape_attempts + 1, TBw2Escape.MAX_ATTEMPTS)
		battle.add(EVENT_RUN, ident, TBw2Escape.RESULT_FAILED)
		return false
	if sure == "item":
		battle.add(EVENT_RUN, ident, TBw2Escape.RESULT_ESCAPED, "item", _item_of(user))
	elif sure == "ability":
		battle.add(EVENT_RUN, ident, TBw2Escape.RESULT_ESCAPED, "ability", _ability_of(user))
	else:
		battle.add(EVENT_RUN, ident, TBw2Escape.RESULT_ESCAPED)
	outcome = OUTCOME_RAN
	battle.tie()
	return true


## The foe a Ball is thrown at: the first wild Pokémon standing (`ThrowBall`).
func capture_target() -> PSPokemon:
	if _stream == null or _stream.battle == null:
		return null
	for mon: Variant in (_stream.battle.getSide(WILD) as PSSide).active:
		if mon != null and not JS.truthy((mon as PSPokemon).fainted):
			return mon as PSPokemon
	return null


func _ball_refusal(target: PSPokemon) -> String:
	if target == null:
		return REJECT_INVALID
	if bool(_context.get("raid", false)):
		return REJECT_RAID
	var standing: int = 0
	for mon: Variant in (_stream.battle.getSide(WILD) as PSSide).active:
		if mon != null and not JS.truthy((mon as PSPokemon).fainted):
			standing += 1
	if standing > 1:
		return REJECT_TWO_TARGETS
	if JS.truthy(target.isSemiInvulnerable()):
		return REJECT_HIDDEN
	return ""


func _throw_ball(target: PSPokemon, ball: String) -> bool:
	var battle: PSBattle = _stream.battle
	var species: String = String(JS.getp(target.species, "name"))
	var caught_species: Array = _context.get("caught_species", [])
	var types: PackedStringArray = PackedStringArray()
	for type_name: Variant in target.getTypes():
		types.append(String(type_name))
	var ctx: Dictionary = {
		"ball": ball,
		"species": species,
		"max_hp": int(target.maxhp),
		"hp": int(target.hp),
		"status": String(target.status) if target.status != null else "",
		"level": int(target.level),
		"types": types,
		"turn": maxi(0, int(battle.turn) - 1),
		"already_caught": caught_species.has(BattleUtils.to_id(String(JS.getp(target.species, "baseSpecies")))),
		"dex_caught": int(_context.get("dex_caught", 0)),
		"dark_grass": bool(_context.get("dark_grass", false)),
		"fishing": bool(_context.get("fishing", false)),
		"dark_place": bool(_context.get("dark_place", false)),
		"night": bool(_context.get("night", false)),
	}
	var result: Dictionary = TBw2Capture.attempt(ctx, _random)
	var is_caught: bool = bool(result["caught"])
	battle.add(EVENT_BALL, String(target.toString()), ball, str(int(result["shakes"])), "1" if is_caught else "0",
		"1" if bool(result["critical"]) else "0")
	if not is_caught:
		return false
	caught = _state_of(target)
	caught["index"] = _wild_team.find(target)
	caught["ball"] = ball
	outcome = OUTCOME_CAUGHT
	if bool(_context.get("capture_exp", false)):
		_note_faced()
		var caught_index: int = int(caught["index"])
		_awarded[caught_index] = true
		var lines: Array = battle.log
		for line: String in _award(caught_index):
			lines.append(line)
	battle.win(PLAYER)
	return true


## Whether a battle item (`TBw2Items.TAG_BATTLE_ITEM`) would do something for `mon`
## (`IsStatChangeValid`, Dire Hit's flag, Guard Spec.'s Mist), and what of it: the stages it
## raises, the critical-hit flag, the side's Mist.
func battle_item_effects(mon: PSPokemon, item_id: String) -> Dictionary:
	var params: Dictionary = _items.get(item_id, {})
	var result: Dictionary = {}
	var boosts: Dictionary = {}
	for key: String in TBw2Items.BATTLE_STAGES:
		var amount: int = int(params.get(key, 0))
		var stat: String = TBw2Items.BATTLE_STAGES[key]
		if amount > 0 and int(JS.getp(mon.boosts, stat)) < 6:
			boosts[stat] = amount
	if not boosts.is_empty():
		result["boosts"] = boosts
	if int(params.get(TBw2Items.BATTLE_CRIT, 0)) > 0 and not JS.truthy(JS.getp(mon.volatiles, "focusenergy")):
		result["crit"] = true
	if bool(params.get(TBw2Items.BATTLE_GUARD, false)) and not JS.truthy(JS.getp(mon.side.sideConditions, "mist")):
		result["guard"] = true
	return result


## Why the battle item `item_id` cannot be used by the player's Pokémon in `slot` now, or "".
func battle_item_refusal(slot: int, item_id: String) -> String:
	if _stream == null or _stream.battle == null:
		return ""
	var player: PSSide = _stream.battle.getSide(PLAYER)
	var mon: PSPokemon = player.active[slot] if slot >= 0 and slot < player.active.size() else null
	if mon == null or battle_item_effects(mon, item_id).is_empty():
		return REJECT_NO_EFFECT
	return ""


## `BagItemRaiseStat`, `BagItemDireHit` (the flag Focus Energy sets) and `BagItemGuardSpec` (Mist on
## the user's side), on the Pokémon choosing; false when it would do nothing.
func _use_battle_item(mon: PSPokemon, item_id: String) -> bool:
	var effects: Dictionary = battle_item_effects(mon, item_id)
	if effects.is_empty():
		return false
	var battle: PSBattle = _stream.battle
	battle.add(EVENT_ITEM, String((battle.getSide(PLAYER) as PSSide).name), item_id)
	if effects.has("boosts"):
		battle.boost(effects["boosts"], mon, mon)
	if effects.has("crit"):
		mon.addVolatile("focusenergy", mon)
	if effects.has("guard"):
		mon.side.addSideCondition("mist", mon)
	return true


func _use_medicine(mon: PSPokemon, item_id: String) -> bool:
	var params: Dictionary = _items.get(item_id, {})
	var battle: PSBattle = _stream.battle
	var max_hp: int = int(mon.maxhp)
	var fainted: bool = JS.truthy(mon.fainted)
	var ident: String = String(mon.toString())
	if bool(params.get("revive", false)):
		if not fainted:
			return false
		battle.add(EVENT_ITEM, String((battle.getSide(PLAYER) as PSSide).name), item_id)
		mon.fainted = false
		mon.faintQueued = false
		mon.status = ""
		mon.hp = clampi(_amount(int(params.get("hp_restore_amount", AMOUNT_FULL)), max_hp), 1, max_hp)
		mon.side.pokemonLeft = int(mon.side.pokemonLeft) + 1
		battle.add(EVENT_REVIVED, ident, "%d/%d" % [int(mon.hp), max_hp])
		return true
	if fainted:
		return false
	var heals: bool = bool(params.get("hp_restore", false)) and int(mon.hp) < max_hp
	var status: String = String(mon.status) if mon.status != null else ""
	var cures: bool = false
	for effect: String in STATUS_HEALS:
		if bool(params.get(effect, false)) and STATUS_HEALS[effect].has(status):
			cures = true
	if not heals and not cures:
		return false
	battle.add(EVENT_ITEM, String((battle.getSide(PLAYER) as PSSide).name), item_id)
	if heals:
		mon.hp = mini(max_hp, int(mon.hp) + _amount(int(params.get("hp_restore_amount", 0)), max_hp))
		if JS.truthy(mon.isActive):
			battle.add("-heal", ident, mon.getHealth, "[silent]")
		battle.add(EVENT_HEALED, ident, "%d/%d" % [int(mon.hp), max_hp])
	if cures:
		mon.clearStatus()
		battle.add(EVENT_CURED, ident, status)
	return true


static func _amount(value: int, max_hp: int) -> int:
	match value:
		AMOUNT_FULL:
			return max_hp
		AMOUNT_HALF:
			return maxi(1, max_hp / 2)
		AMOUNT_QUARTER:
			return maxi(1, max_hp / 4)
	return value


func _random(n: int) -> int:
	return int(_stream.battle.random(n))


func _item_of(mon: PSPokemon) -> String:
	if mon.item == null or JS.truthy(mon.ignoringItem()):
		return ""
	return String(mon.item)


func _ability_of(mon: PSPokemon) -> String:
	if mon.ability == null or JS.truthy(mon.ignoringAbility()):
		return ""
	return String(mon.ability)


## Who faced whom (`BattleMon_AddConfrontRec`): every wild Pokémon on the field records the
## player's Pokémon on the field with it.
func _note_faced() -> void:
	if _stream == null or _stream.battle == null:
		return
	var player: PSSide = _stream.battle.getSide(PLAYER)
	var wild: PSSide = _stream.battle.getSide(WILD)
	for foe: Variant in wild.active:
		var foe_index: int = _wild_team.find(foe)
		if foe == null or foe_index < 0:
			continue
		var faced: Dictionary = _faced.get(foe_index, {})
		for mon: Variant in player.active:
			var index: int = _player_team.find(mon)
			if mon != null and index >= 0 and not JS.truthy((mon as PSPokemon).fainted):
				faced[index] = true
		_faced[foe_index] = faced


func _flush_log() -> void:
	if _stream != null and _stream.battle != null and not _party.is_empty() and _player_team.size() > 0:
		_note_faced()
		_insert_experience()
	super._flush_log()


func _insert_experience() -> void:
	var lines: Array = _stream.battle.log
	var i: int = _log_position
	while i < lines.size():
		var text: String = String(lines[i])
		i += 1
		if not text.begins_with("|faint|" + WILD):
			continue
		var foe_index: int = _fainted_foe(text.get_slice("|", 2))
		if foe_index < 0:
			continue
		_awarded[foe_index] = true
		var added: PackedStringArray = _award(foe_index)
		for j: int in added.size():
			lines.insert(i + j, added[j])
		i += added.size()


func _fainted_foe(ident: String) -> int:
	var name: String = ident.substr(ident.find(": ") + 2)
	for index: int in _wild_team.size():
		var mon: PSPokemon = _wild_team[index] as PSPokemon
		if _awarded.has(index) or (not JS.truthy(mon.fainted) and int(mon.hp) > 0):
			continue
		if String(mon.name) == name:
			return index
	return -1


func _award(foe_index: int) -> PackedStringArray:
	var foe: PSPokemon = _wild_team[foe_index] as PSPokemon
	var species: String = String(JS.getp(foe.species, "name"))
	var faced: Dictionary = _faced.get(foe_index, {})
	var members: Array[Dictionary] = []
	for i: int in _player_team.size():
		var mon: PSPokemon = _player_team[i] as PSPokemon
		var record: Dictionary = results[i] if i < results.size() else {}
		var table: Array = record.get("exp_table", [])
		members.append({
			"fainted": JS.truthy(mon.fainted) or int(mon.hp) <= 0,
			"faced": faced.has(i),
			"item": _item_of(mon),
			"level": int(mon.level),
			"max_total": int(table[MAX_LEVEL]) if table.size() > MAX_LEVEL else 0,
			"traded": bool(record.get("traded", false)),
			"foreign": bool(record.get("foreign", false)),
		})
	var gains: PackedInt32Array = TBw2Experience.award(TBw2SpeciesData.base_exp(species), int(foe.level), members, bool(_context.get("trainer", false)))
	var added: PackedStringArray = PackedStringArray()
	var species_yield: Dictionary[String, int] = TBw2SpeciesData.ev_yield(species)
	for i: int in gains.size():
		if gains[i] <= 0 or i >= results.size():
			continue
		var mon: PSPokemon = _player_team[i] as PSPokemon
		var record: Dictionary = results[i]
		var evs: Dictionary[String, int] = {}
		var stored: Dictionary = record.get("evs", {})
		for stat: String in TBw2SpeciesData.EV_STATS:
			evs[stat] = int(stored.get(stat, 0))
		TBw2Experience.add_evs(evs, species_yield, _item_of(mon), bool(record.get("pokerus", false)), MAX_EV, MAX_EV_TOTAL)
		record["evs"] = evs
		record["evs_gained"] = true
		var limit: int = int(record.get("exp_limit", -1))
		if limit >= 0:
			gains[i] = clampi(limit - int(record.get("experience", 0)), 0, gains[i])
			if gains[i] <= 0:
				continue
		var boosted: bool = TBw2Experience.is_boosted(members[i])
		var bounds: Vector2i = _level_bounds(record, int(record.get("level", int(mon.level))))
		added.append("|%s|%s|%d|%s|%d|%d|%d" % [EVENT_EXP, String(mon.toString()), gains[i], "1" if boosted else "0",
			int(record.get("experience", 0)), bounds.x, bounds.y])
		record["gained"] = int(record.get("gained", 0)) + gains[i]
		added.append_array(_gain(mon, record, gains[i]))
	return added


func _gain(mon: PSPokemon, record: Dictionary, amount: int) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var table: Array = record.get("exp_table", [])
	var level: int = int(record.get("level", int(mon.level)))
	var top: int = int(table[MAX_LEVEL]) if table.size() > MAX_LEVEL else 0
	var experience: int = mini(int(record.get("experience", 0)) + amount, top) if top > 0 else int(record.get("experience", 0)) + amount
	record["experience"] = experience
	while level < MAX_LEVEL and table.size() > level + 1 and experience >= int(table[level + 1]):
		level += 1
		record["level"] = level
		_level_up(mon, record, level)
		var bounds: Vector2i = _level_bounds(record, level)
		lines.append("|%s|%s|%d|%d/%d|%d|%d|%d" % [EVENT_LEVEL, String(mon.toString()), level, int(mon.hp), int(mon.maxhp), bounds.x, bounds.y, experience])
		var learnset: Dictionary = record.get("learnset", {})
		for move_id: Variant in learnset.get(str(level), []):
			lines.append_array(_learn(mon, record, String(move_id)))
	return lines


## The experience a level starts at and the next one's (equal at the top level).
static func _level_bounds(record: Dictionary, level: int) -> Vector2i:
	var table: Array = record.get("exp_table", [])
	var begin: int = int(table[level]) if table.size() > level else 0
	var next: int = int(table[level + 1]) if table.size() > level + 1 else begin
	return Vector2i(begin, next)


## A level gained in battle: the simulator's Pokémon takes the level and the new EVs, its stats are
## recalculated and its HP grows by as much as its maximum.
func _level_up(mon: PSPokemon, record: Dictionary, level: int) -> void:
	var battle: PSBattle = _stream.battle
	mon.level = level
	JS.setp(mon.set_, "level", level)
	var evs: Variant = JS.getp(mon.set_, "evs")
	var gained: Dictionary = record.get("evs", {})
	if evs != null:
		for stat: String in TBw2SpeciesData.EV_STATS:
			JS.setp(evs, stat, int(gained.get(stat, 0)))
	var stats: Variant = battle.spreadModify(JS.getp(mon.species, "baseStats"), mon.set_)
	var new_max: int = int(JS.getp(stats, "hp"))
	var grow: int = new_max - int(mon.baseMaxhp)
	mon.setSpecies(mon.species)
	if not JS.truthy(mon.fainted):
		mon.baseMaxhp = new_max
		mon.maxhp = new_max
		mon.hp = clampi(int(mon.hp) + maxi(0, grow), 1, new_max)
	mon.details = mon.getUpdatedDetails()


## A member of the player's battle team evolved during the battle (`FLAG_BATTLE_EVOLUTION`): the
## simulator's Pokémon becomes `species` for good, with `max_hp` and `hp`, and `moves` (the moves it
## has after learning, slots of moves it kept keep their PP). Called while the simulator waits for a
## choice.
func evolve_member(position: int, species: String, moves: PackedStringArray, max_hp: int, hp: int) -> void:
	if position < 0 or position >= _player_team.size():
		return
	var mon: PSPokemon = _player_team[position] as PSPokemon
	mon.formeChange(BattleUtils.to_id(species), null, true)
	mon.baseMaxhp = max_hp
	mon.maxhp = max_hp
	mon.hp = clampi(hp, 0, max_hp)
	var kept: Dictionary = {}
	for slot: Variant in mon.baseMoveSlots:
		kept[String(JS.getp(slot, "id"))] = slot
	var slots: Array = []
	for move_id: String in moves:
		if kept.has(move_id):
			slots.append(kept[move_id])
			continue
		var move: Variant = _stream.battle.dex.moves.get_(move_id)
		if not JS.truthy(move):
			continue
		var pp: int = int(JS.getp(move, "pp"))
		slots.append({"move": String(JS.getp(move, "name")), "id": move_id, "pp": pp, "maxpp": pp, "target": JS.getp(move, "target"),
			"disabled": false, "disabledSource": "", "used": false})
	var same: bool = is_same(mon.moveSlots, mon.baseMoveSlots)
	mon.baseMoveSlots = slots
	mon.moveSlots = slots if same else slots.duplicate()
	if position < results.size():
		results[position]["moves"] = Array(moves)


func _learn(mon: PSPokemon, record: Dictionary, move_id: String) -> PackedStringArray:
	var moves: Array = record.get("moves", [])
	var move: Variant = _stream.battle.dex.moves.get_(move_id)
	var move_name: String = String(JS.getp(move, "name")) if JS.truthy(move) else move_id
	if moves.has(move_id):
		return PackedStringArray()
	var ident: String = String(mon.toString())
	if moves.size() >= MAX_MOVES:
		return PackedStringArray(["|%s|%s|%s" % [EVENT_NO_LEARN, ident, move_name]])
	moves.append(move_id)
	record["moves"] = moves
	var learned: Array = record.get("learned", [])
	learned.append(move_id)
	record["learned"] = learned
	if JS.truthy(move):
		var pp: int = int(JS.getp(move, "pp"))
		var slot: Dictionary = {"move": move_name, "id": move_id, "pp": pp, "maxpp": pp, "target": JS.getp(move, "target"),
			"disabled": false, "disabledSource": "", "used": false}
		(mon.baseMoveSlots as Array).append(slot)
		if not is_same(mon.moveSlots, mon.baseMoveSlots):
			(mon.moveSlots as Array).append(slot)
	return PackedStringArray(["|%s|%s|%s" % [EVENT_LEARN, ident, move_name]])


## The player had the party member at `position` forget the move in `slot` for `move_id` (a move
## it had no room for): the record and, while the battle goes on, the simulator's Pokémon take it.
func replace_move(position: int, slot: int, move_id: String) -> void:
	if position < 0 or position >= results.size() or slot < 0:
		return
	var record: Dictionary = results[position]
	var moves: Array = record.get("moves", [])
	if slot < moves.size():
		moves[slot] = move_id
		record["moves"] = moves
	if _stream == null or _stream.battle == null or position >= _player_team.size():
		return
	var mon: PSPokemon = _player_team[position] as PSPokemon
	var move: Variant = _stream.battle.dex.moves.get_(move_id)
	var slots: Array = mon.baseMoveSlots as Array
	if not JS.truthy(move) or slot >= slots.size():
		return
	var pp: int = int(JS.getp(move, "pp"))
	var same: bool = is_same(mon.moveSlots, mon.baseMoveSlots)
	slots[slot] = {"move": String(JS.getp(move, "name")), "id": move_id, "pp": pp, "maxpp": pp, "target": JS.getp(move, "target"),
		"disabled": false, "disabledSource": "", "used": false}
	if not same and slot < (mon.moveSlots as Array).size():
		(mon.moveSlots as Array)[slot] = slots[slot]


func _close() -> void:
	if _stream != null and _stream.battle != null:
		_snapshot()
	super._close()


func _snapshot() -> void:
	var battle: PSBattle = _stream.battle
	if outcome.is_empty():
		var player: PSSide = battle.getSide(PLAYER)
		outcome = OUTCOME_LOST if int(player.pokemonLeft) <= 0 or winner_side == WILD else OUTCOME_WON
	for i: int in mini(_player_team.size(), results.size()):
		var state: Dictionary = _state_of(_player_team[i] as PSPokemon)
		var record: Dictionary = results[i]
		for key: String in state:
			record[key] = state[key]


func _state_of(mon: PSPokemon) -> Dictionary:
	var fainted: bool = JS.truthy(mon.fainted) or int(mon.hp) <= 0
	var status: String = String(mon.status) if mon.status != null else ""
	var pp: Array = []
	var ids: Array = []
	for slot: Variant in mon.baseMoveSlots:
		pp.append(int(JS.getp(slot, "pp")))
		ids.append(String(JS.getp(slot, "id")))
	var hp: int = 0 if fainted else int(mon.getUndynamaxedHP())
	var item: String = String(mon.item) if mon.item != null else ""
	return {"hp": hp, "status": "" if fainted or status == "fnt" else status, "fainted": fainted, "pp": pp, "pp_moves": ids,
		"item": item, "item_knocked_off": JS.truthy(mon.itemKnockedOff)}
