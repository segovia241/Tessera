class_name TBw2Options
extends RefCounted
## The options Black 2 / White 2 has on top of the runtime's: battle scene (move animations) and
## battle style (shift or set), under their own section, and the DexNav (not in B2W2: a player's
## choice to have the DexNav before the game gives it, in the Game section; a pause menu that names it
## in `TStartMenuScreen.entry_settings` shows its entry). Defined as `TSettings` options and described
## for the options screen. Battle code reads them with `battle_animations()` and
## `battle_style()`.

const BATTLE_SCENE: StringName = &"pokebw2/battle_scene"
const BATTLE_STYLE: StringName = &"pokebw2/battle_style"
const DEXNAV: StringName = &"pokebw2/dexnav"
const SECTION_BATTLE: StringName = &"pokebw2.battle"
const STYLE_SHIFT: int = 0
const STYLE_SET: int = 1
const SECTION_ORDER: int = 40


static func define() -> void:
	TSettings.define(BATTLE_SCENE, true)
	TSettings.define(BATTLE_STYLE, STYLE_SHIFT)
	TSettings.define(DEXNAV, false)
	TSettings.define_section(SECTION_BATTLE, "OPTIONS_SECTION_BATTLE", SECTION_ORDER)
	TSettings.describe(BATTLE_SCENE, "OPTIONS_BATTLE_SCENE", TSettings.Kind.TOGGLE, SECTION_BATTLE, 10).hint("OPTIONS_HINT_BATTLE_SCENE")
	var style: TSettings.Option = TSettings.describe(BATTLE_STYLE, "OPTIONS_BATTLE_STYLE", TSettings.Kind.CHOICE, SECTION_BATTLE, 20).hint("OPTIONS_HINT_BATTLE_STYLE")
	style.add_choice(STYLE_SHIFT, "OPTIONS_BATTLE_STYLE_SHIFT").add_choice(STYLE_SET, "OPTIONS_BATTLE_STYLE_SET")
	TSettings.describe(DEXNAV, "OPTIONS_DEXNAV", TSettings.Kind.TOGGLE, TSettings.SECTION_GAME, 50).hint("OPTIONS_HINT_DEXNAV")


## Whether battles show move animations (BATTLE SCENE: ON).
static func battle_animations() -> bool:
	return bool(TSettings.value(BATTLE_SCENE, true))


## `STYLE_SHIFT` (the player may switch when a foe faints) or `STYLE_SET`; always `STYLE_SET` under the
## Nuzlocke's set style clause (`TBw2Nuzlocke.SET_STYLE`). Nothing asks to switch yet when a trainer's
## Pokémon faints, so the style changes nothing in battle for now.
static func battle_style() -> int:
	if TBw2Nuzlocke.clause(TBw2Nuzlocke.SET_STYLE):
		return STYLE_SET
	return int(TSettings.value(BATTLE_STYLE, STYLE_SHIFT))
