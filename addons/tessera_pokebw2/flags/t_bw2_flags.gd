class_name TBw2Flags
extends RefCounted
## The game flags of Pokémon projects (`TGameFlags`): the eight Unova gym badges, with
## pokeemerald's names (`FLAG_BADGE01_GET`..`FLAG_BADGE08_GET`, all off), and what the field lets
## the player do (`FLAG_CAN_SURF`, on: B2W2 asks for no badge to surf; `FLAG_NO_ENCOUNTERS`, off:
## no wild Pokémon while walking when on; `VAR_REPEL_STEP_COUNT`, the steps Repel lasts), and
## `FLAG_BATTLE_EVOLUTION` (off): a Pokémon that grows a level in a battle evolves right there, over
## the battle, instead of after it (NoomEngine's `battle_evolution`), and `FLAG_CAPTURE_EXP` (on): a
## caught wild Pokémon gives its experience as a fainted one does (B2W2 gives none), and
## `FLAG_BATTLE_DYNAMAX` (off): the player's and the trainers' Pokémon may Dynamax in the game's
## battles, once a side and battle, and `FLAG_BATTLE_TERA` (off): they may Terastallize, with the
## same limit (Gen 5 has neither), and `FLAG_FIELD_MOVES_WITHOUT_LEARNING` (off): a field move
## (Cut, Surf...) can be used when a party Pokémon can learn it, without knowing it (La Base de Sky's
## `USE_HM_WITHOUT_LEARNING_THEM`; B2W2 asks for one that knows it), and `FLAG_SURF_RUN` (off):
## holding the run button while surfing goes twice as fast (`TPlayerController.swim_run_speed`; B2W2
## and Emerald surf at one speed, the run button does nothing). The pause menu's entries a game
## may hide until the player gets them (`MENU_FLAGS`, all on, so a menu that does not name them in its
## `TStartMenuScreen.entry_flags` shows them as before): `FLAG_SYS_POKEMON_GET` (the party),
## `FLAG_SYS_POKEDEX_GET`, `FLAG_SYS_DEXNAV_GET`, `FLAG_SYS_TOWN_MAP_GET`, `FLAG_SYS_PC_GET` (the PC
## boxes) and `FLAG_SYS_LINK_GET` (the link menu), named as pokeemerald's `FLAG_SYS_POKEDEX_GET`. The
## special `GetBadgeCount` counts the badges. A game turns a default around with the project setting
## `tessera/flags/<name>` and changes the values from scripts (`setflag`, `clearflag`).

const OWNER: StringName = &"pokebw2"
const SECTION_BADGES: String = "BW2_FLAGS_SECTION_BADGES"
const SECTION_FIELD: String = "BW2_FLAGS_SECTION_FIELD"
const SECTION_MENU: String = "BW2_FLAGS_SECTION_MENU"
const BADGES_ORDER: int = 20
const MENU_ORDER: int = 25
const FIELD_ORDER: int = 30
const BADGE_COUNT: int = 8
const BADGE_FORMAT: String = "FLAG_BADGE%02d_GET"
const BADGE_LABEL_FORMAT: String = "BW2_FLAG_BADGE_%02d"
const CAN_SURF: StringName = &"FLAG_CAN_SURF"
const NO_ENCOUNTERS: StringName = &"FLAG_NO_ENCOUNTERS"
const REPEL_STEPS: StringName = &"VAR_REPEL_STEP_COUNT"
const REPEL_MAX: int = 255
const BATTLE_EVOLUTION: StringName = &"FLAG_BATTLE_EVOLUTION"
const CAPTURE_EXP: StringName = &"FLAG_CAPTURE_EXP"
const BATTLE_DYNAMAX: StringName = &"FLAG_BATTLE_DYNAMAX"
const BATTLE_TERA: StringName = &"FLAG_BATTLE_TERA"
const FIELD_MOVES_WITHOUT_LEARNING: StringName = &"FLAG_FIELD_MOVES_WITHOUT_LEARNING"
const SURF_RUN: StringName = &"FLAG_SURF_RUN"
const POKEMON_GET: StringName = &"FLAG_SYS_POKEMON_GET"
const POKEDEX_GET: StringName = &"FLAG_SYS_POKEDEX_GET"
const DEXNAV_GET: StringName = &"FLAG_SYS_DEXNAV_GET"
const TOWN_MAP_GET: StringName = &"FLAG_SYS_TOWN_MAP_GET"
const PC_GET: StringName = &"FLAG_SYS_PC_GET"
const LINK_GET: StringName = &"FLAG_SYS_LINK_GET"
## The pause menu's flags, in their order in the debug menu.
const MENU_FLAGS: Array[StringName] = [POKEMON_GET, POKEDEX_GET, DEXNAV_GET, TOWN_MAP_GET, PC_GET, LINK_GET]


static func register() -> void:
	TGameFlags.define_section(SECTION_BADGES, BADGES_ORDER)
	TGameFlags.define_section(SECTION_FIELD, FIELD_ORDER)
	TGameFlags.define_section(SECTION_MENU, MENU_ORDER)
	for flag_name: StringName in MENU_FLAGS:
		var shown: TGameFlags.Definition = TGameFlags.define_switch(flag_name, true, "BW2_" + String(flag_name), SECTION_MENU, OWNER)
		shown.description_key = "BW2_" + String(flag_name) + "_INFO"
	for number: int in range(1, BADGE_COUNT + 1):
		var badge: TGameFlags.Definition = TGameFlags.define_switch(badge_flag(number), false, BADGE_LABEL_FORMAT % number, SECTION_BADGES, OWNER)
		badge.description_key = "BW2_FLAG_BADGE_INFO"
	var surf: TGameFlags.Definition = TGameFlags.define_switch(CAN_SURF, true, "BW2_FLAG_CAN_SURF", SECTION_FIELD, OWNER)
	surf.description_key = "BW2_FLAG_CAN_SURF_INFO"
	var blocked: TGameFlags.Definition = TGameFlags.define_switch(NO_ENCOUNTERS, false, "BW2_FLAG_NO_ENCOUNTERS", SECTION_FIELD, OWNER)
	blocked.description_key = "BW2_FLAG_NO_ENCOUNTERS_INFO"
	var repel: TGameFlags.Definition = TGameFlags.define_number(REPEL_STEPS, 0, 0, REPEL_MAX, "BW2_FLAG_REPEL_STEPS", SECTION_FIELD, OWNER)
	repel.description_key = "BW2_FLAG_REPEL_STEPS_INFO"
	repel.presets = PackedInt32Array([100, 200, 250])
	var in_battle: TGameFlags.Definition = TGameFlags.define_switch(BATTLE_EVOLUTION, false, "BW2_FLAG_BATTLE_EVOLUTION", SECTION_FIELD, OWNER)
	in_battle.description_key = "BW2_FLAG_BATTLE_EVOLUTION_INFO"
	var capture: TGameFlags.Definition = TGameFlags.define_switch(CAPTURE_EXP, true, "BW2_FLAG_CAPTURE_EXP", SECTION_FIELD, OWNER)
	capture.description_key = "BW2_FLAG_CAPTURE_EXP_INFO"
	var dynamax: TGameFlags.Definition = TGameFlags.define_switch(BATTLE_DYNAMAX, false, "BW2_FLAG_BATTLE_DYNAMAX", SECTION_FIELD, OWNER)
	dynamax.description_key = "BW2_FLAG_BATTLE_DYNAMAX_INFO"
	var tera: TGameFlags.Definition = TGameFlags.define_switch(BATTLE_TERA, false, "BW2_FLAG_BATTLE_TERA", SECTION_FIELD, OWNER)
	tera.description_key = "BW2_FLAG_BATTLE_TERA_INFO"
	var unlearned: TGameFlags.Definition = TGameFlags.define_switch(FIELD_MOVES_WITHOUT_LEARNING, false, "BW2_FLAG_FIELD_MOVES_WITHOUT_LEARNING", SECTION_FIELD, OWNER)
	unlearned.description_key = "BW2_FLAG_FIELD_MOVES_WITHOUT_LEARNING_INFO"
	var surf_run: TGameFlags.Definition = TGameFlags.define_switch(SURF_RUN, false, "BW2_FLAG_SURF_RUN", SECTION_FIELD, OWNER)
	surf_run.description_key = "BW2_FLAG_SURF_RUN_INFO"
	TPlayerController.swim_run_allowed = surf_runs
	TScript.register_special("GetBadgeCount", badge_count_special)


## The flag of badge `number` (1..8): `FLAG_BADGE01_GET`...
static func badge_flag(number: int) -> StringName:
	return StringName(BADGE_FORMAT % number)


static func has_badge(number: int) -> bool:
	return TGameFlags.flag(badge_flag(number))


static func badge_count() -> int:
	var count: int = 0
	for number: int in range(1, BADGE_COUNT + 1):
		if has_badge(number):
			count += 1
	return count


static func badge_count_special(_ctx: TScriptContext) -> Variant:
	return badge_count()


## Whether the game lets the player surf out of battle.
static func can_surf() -> bool:
	return TGameFlags.flag(CAN_SURF)


## Whether a field move may be used by a party Pokémon that can learn it without knowing it.
static func field_moves_without_learning() -> bool:
	return TGameFlags.flag(FIELD_MOVES_WITHOUT_LEARNING)


## Whether the run button makes surfing faster (`FLAG_SURF_RUN`).
static func surf_runs() -> bool:
	return TGameFlags.flag(SURF_RUN)


## Whether walking never meets wild Pokémon (`FLAG_NO_ENCOUNTERS`, the debug menu's switch).
static func no_encounters() -> bool:
	return TGameFlags.flag(NO_ENCOUNTERS)


## The steps Repel still lasts (`VAR_REPEL_STEP_COUNT`; B2W2 keeps them in its encounter save).
static func repel_steps() -> int:
	return TGameFlags.number(REPEL_STEPS)


static func set_repel_steps(steps: int) -> void:
	TGameFlags.set_value(REPEL_STEPS, clampi(steps, 0, REPEL_MAX))
