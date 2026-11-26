class_name TBw2Flags
extends RefCounted
## The game flags of Pokémon projects (`TGameFlags`): the eight Unova gym badges, with
## pokeemerald's names (`FLAG_BADGE01_GET`..`FLAG_BADGE08_GET`, all off), and what the field lets
## the player do (`FLAG_CAN_SURF`, on: B2W2 asks for no badge to surf). The special
## `GetBadgeCount` counts the badges. A game turns a default around with the project setting
## `tessera/flags/<name>` and changes the values from scripts (`setflag`, `clearflag`).

const OWNER: StringName = &"pokebw2"
const SECTION_BADGES: String = "BW2_FLAGS_SECTION_BADGES"
const SECTION_FIELD: String = "BW2_FLAGS_SECTION_FIELD"
const BADGES_ORDER: int = 20
const FIELD_ORDER: int = 30
const BADGE_COUNT: int = 8
const BADGE_FORMAT: String = "FLAG_BADGE%02d_GET"
const BADGE_LABEL_FORMAT: String = "BW2_FLAG_BADGE_%02d"
const CAN_SURF: StringName = &"FLAG_CAN_SURF"


static func register() -> void:
	TGameFlags.define_section(SECTION_BADGES, BADGES_ORDER)
	TGameFlags.define_section(SECTION_FIELD, FIELD_ORDER)
	for number: int in range(1, BADGE_COUNT + 1):
		var badge: TGameFlags.Definition = TGameFlags.define_switch(badge_flag(number), false, BADGE_LABEL_FORMAT % number, SECTION_BADGES, OWNER)
		badge.description_key = "BW2_FLAG_BADGE_INFO"
	var surf: TGameFlags.Definition = TGameFlags.define_switch(CAN_SURF, true, "BW2_FLAG_CAN_SURF", SECTION_FIELD, OWNER)
	surf.description_key = "BW2_FLAG_CAN_SURF_INFO"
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
