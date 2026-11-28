class_name PSDexMod
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var BASE_MOD: Variant = null
static var DATA_DIR: Variant = null
static var MODS_DIR: Variant = null
static var dexes: Variant = null
static var DATA_TYPES: Variant = null
static var DATA_FILES: Variant = null
static var toID: Variant = null
static var Dex: Variant = null

static func _static_init() -> void:
	BASE_MOD = "gen9"
	DATA_DIR = "res://addons/tessera_pokebw2/battle/showdown/dex_data"
	MODS_DIR = "res://addons/tessera_pokebw2/battle/showdown/dex_mods"
	dexes = {}
	DATA_TYPES = ["Abilities", "Rulesets", "FormatsData", "Items", "Learnsets", "Moves", "Natures", "Pokedex", "Scripts", "Conditions", "TypeChart", "PokemonGoData"]
	DATA_FILES = {"Abilities": "abilities", "Rulesets": "rulesets", "FormatsData": "formats-data", "Items": "items", "Learnsets": "learnsets", "Moves": "moves", "Natures": "natures", "Pokedex": "pokedex", "PokemonGoData": "pokemongo", "Scripts": "scripts", "Conditions": "conditions", "TypeChart": "typechart"}
	toID = PSDexDataMod.toID
	JS.setp(PSDexMod.dexes, "base", PSModdedDex.new())
	JS.setp(PSDexMod.dexes, PSDexMod.BASE_MOD, JS.getp(PSDexMod.dexes, "base"))
	Dex = JS.getp(PSDexMod.dexes, "base")
