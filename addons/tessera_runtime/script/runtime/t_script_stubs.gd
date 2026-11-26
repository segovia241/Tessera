class_name TScriptStubs
extends RefCounted
## Script commands and specials that need a system the runtime does not have (items, party,
## battles, shops, weather, the event camera...). Each is registered as a stub: running it reports
## that the command is not available, sets VAR_RESULT to 0 and the script goes on. A module makes
## one real with `TScript.register(name, handler)` (or `TScript.register_special`).

const COMMANDS: PackedStringArray = [
	"trainerbattle_single", "trainerbattle_two_trainers", "trainerbattle_no_intro", "setwildbattle", "dowildbattle",
	"givemon", "getpartysize", "setmonexp", "setmonexpleft", "teachmove", "choosestarter", "checkpartymove",
	"bufferspeciesname", "playmoncry", "waitmoncry",
	"giveitem", "finditem", "additem", "removeitem", "checkitem", "checkitemspace", "bufferitemname", "pokemart",
	"addmoney", "removemoney", "checkmoney",
	"setweather", "doweather", "resetweather",
	"getseason", "setseason", "resetseason", "seasonbanner",
	"setrespawn", "dofieldeffect", "waitfieldeffect", "emote",
	"camerafree", "cameramoveto", "cameramovetoxy", "cameramoveby", "camerawait", "camerareturn", "camerabind", "camerashake",
]
const SPECIALS: PackedStringArray = [
	"HealPlayerParty", "RecargarTeraorbe", "ShowPokemonStorageSystemPC", "GetBadgeCount", "GetBattleOutcome",
	"SpawnCameraObject", "RemoveCameraObject",
]


static func register_all() -> void:
	for command: String in COMMANDS:
		TScript.register_stub(command)
	for special: String in SPECIALS:
		TScript.register_special(special, special_not_available.bind(special))


static func not_available(ctx: TScriptContext, _args: PackedStringArray, command: String) -> Variant:
	ctx.fail("the command '%s' is not available: no system has registered it (TScript.register)" % command)
	TScript.set_var(TScript.RESULT, 0)
	return null


static func special_not_available(ctx: TScriptContext, special: String) -> Variant:
	ctx.fail("the special '%s' is not available: no system has registered it (TScript.register_special)" % special)
	return 0
