class_name PSFormat
extends PSBasicEffect
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var mod: Variant = null
var desc: Variant = null
var team: Variant = null
var debug: Variant = null
var rated: Variant = null
var gameType: Variant = null
var playerCount: Variant = null
var ruleset: Variant = null
var baseRuleset: Variant = null
var banlist: Variant = null
var restricted: Variant = null
var unbanlist: Variant = null
var customRules: Variant = null
var ruleTable: Variant = null
var onBegin: Variant = null
var noLog: Variant = null
var hasValue: Variant = null
var onValidateRule: Variant = null
var mutuallyExclusiveWith: Variant = null
var battle: Variant = null
var pokemon: Variant = null
var queue: Variant = null
var field: Variant = null
var actions: Variant = null
var side: Variant = null
var challengeShow: Variant = null
var searchShow: Variant = null
var bestOfDefault: Variant = null
var teraPreviewDefault: Variant = null
var itemClauseDefault: Variant = null
var threads: Variant = null
var tournamentShow: Variant = null
var checkCanLearn: Variant = null
var getEvoFamily: Variant = null
var getSharedPower: Variant = null
var getSharedItems: Variant = null
var onChangeSet: Variant = null
var onModifySpeciesPriority: Variant = null
var onModifySpecies: Variant = null
var onBattleStart: Variant = null
var onTeamPreview: Variant = null
var onChooseTeam: Variant = null
var onValidateSet: Variant = null
var onValidateTeam: Variant = null
var validateSet: Variant = null
var validateTeam: Variant = null
var section: Variant = null
var column: Variant = null
const _CTOR_FIELDS_PSFormat: Dictionary = {"banlist": true, "baseRuleset": true, "customRules": true, "debug": true, "effectType": true, "gameType": true, "mod": true, "noLog": true, "onBegin": true, "playerCount": true, "rated": true, "restricted": true, "ruleTable": true, "ruleset": true, "unbanlist": true}

func _init(data: Variant = null) -> void:
	if PSObject._skip_init:
		return
	super(data)
	var _t1: Variant = PSUtils.getString(JS.getp(data, "mod"))
	JS.setp(self, "mod", (_t1 if (_t1) else "gen9"))
	var _t2: Variant = PSUtils.getString(JS.getp(data, "effectType"))
	JS.setp(self, "effectType", (_t2 if (_t2) else "Condition"))
	JS.setp(self, "debug", (not not (JS.truthy(JS.getp(data, "debug")))))
	JS.setp(self, "rated", ((JS.getp(data, "rated") if (JS.type_of(JS.getp(data, "rated")) == "string") else (not JS.seq(JS.getp(data, "rated"), false)))))
	JS.setp(self, "gameType", (JS.getp(data, "gameType") if JS.truthy(JS.getp(data, "gameType")) else "singles"))
	JS.setp(self, "ruleset", (JS.getp(data, "ruleset") if JS.truthy(JS.getp(data, "ruleset")) else []))
	JS.setp(self, "baseRuleset", (JS.getp(data, "baseRuleset") if JS.truthy(JS.getp(data, "baseRuleset")) else []))
	JS.setp(self, "banlist", (JS.getp(data, "banlist") if JS.truthy(JS.getp(data, "banlist")) else []))
	JS.setp(self, "restricted", (JS.getp(data, "restricted") if JS.truthy(JS.getp(data, "restricted")) else []))
	JS.setp(self, "unbanlist", (JS.getp(data, "unbanlist") if JS.truthy(JS.getp(data, "unbanlist")) else []))
	JS.setp(self, "customRules", (JS.getp(data, "customRules") if JS.truthy(JS.getp(data, "customRules")) else JS.NULL))
	JS.setp(self, "ruleTable", JS.NULL)
	JS.setp(self, "onBegin", (JS.getp(data, "onBegin") if JS.truthy(JS.getp(data, "onBegin")) else null))
	JS.setp(self, "noLog", (not not (JS.truthy(JS.getp(data, "noLog")))))
	JS.setp(self, "playerCount", ((4 if (((JS.getp(self, "gameType") == "multi")) or ((JS.getp(self, "gameType") == "freeforall"))) else 2)))
	PSDexDataMod.assignMissingFields(self, data)
