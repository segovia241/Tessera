class_name TPokemonText
extends RefCounted
## Translated texts about a Pokémon that the dex does not hold: nature, stat and type names,
## characteristic, the Judge's rating of an IV, dates, and the B2W2 descriptions of moves and
## abilities (`texts_<language>.json` in `TEXT_DIRS`, English when the language has no file).

const TEXT_DIRS: PackedStringArray = ["res://assets/bw2/ui/summary", "res://addons/tessera_pokebw2/art/bw2/ui/summary"]
const STAT_KEYS: Dictionary[String, String] = {"hp": "POKEMON_STAT_HP", "atk": "BATTLE_STAT_ATK", "def": "BATTLE_STAT_DEF",
	"spa": "BATTLE_STAT_SPA", "spd": "BATTLE_STAT_SPD", "spe": "BATTLE_STAT_SPE"}
const JUDGE_KEYS: PackedStringArray = ["POKEMON_JUDGE_0", "POKEMON_JUDGE_1", "POKEMON_JUDGE_2", "POKEMON_JUDGE_3",
	"POKEMON_JUDGE_4", "POKEMON_JUDGE_5"]

static var _texts: Dictionary = {}
static var _texts_locale: String = ""


static func translate(key: String) -> String:
	return String(TranslationServer.translate(StringName(key)))


static func nature_name(name: String) -> String:
	var key: String = "POKEMON_NATURE_" + name.to_upper()
	var text: String = translate(key)
	return name if text == key else text


static func stat_name(id: String) -> String:
	return translate(STAT_KEYS.get(id, id))


static func type_name(name: String) -> String:
	var key: String = "BATTLE_TYPE_" + name.to_upper()
	var text: String = translate(key)
	return name if text == key else text


static func category_name(name: String) -> String:
	var key: String = "POKEMON_CATEGORY_" + name.to_upper()
	var text: String = translate(key)
	return name if text == key else text


static func characteristic(pokemon: TPokemon) -> String:
	if pokemon == null:
		return ""
	var pair: Array = pokemon.characteristic()
	return translate("POKEMON_CHARACTERISTIC_%s_%d" % [String(pair[0]).to_upper(), int(pair[1])])


## The Judge's rating: 0, 1-15, 16-25, 26-29, 30, 31.
static func judge(iv: int) -> String:
	var rank: int = 0
	if iv >= 31:
		rank = 5
	elif iv == 30:
		rank = 4
	elif iv >= 26:
		rank = 3
	elif iv >= 16:
		rank = 2
	elif iv >= 1:
		rank = 1
	return translate(JUDGE_KEYS[rank])


## "YYYY-MM-DD" in the order of the language; anything else comes back as it is.
static func date(iso: String) -> String:
	var parts: PackedStringArray = iso.split("-")
	if parts.size() != 3:
		return iso
	return translate("POKEMON_DATE").format({"year": parts[0], "month": parts[1], "day": parts[2]})


static func thousands(value: int) -> String:
	var digits: String = str(absi(value))
	var result: String = ""
	while digits.length() > 3:
		result = translate("POKEMON_THOUSANDS") + digits.right(3) + result
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + result


static func move_description(move_id: String) -> String:
	return _description("moves", move_id)


static func ability_description(ability_id: String) -> String:
	return _description("abilities", ability_id)


static func release() -> void:
	_texts.clear()
	_texts_locale = ""


static func _description(table: String, id: String) -> String:
	var locale: String = TranslationServer.get_locale().get_slice("_", 0)
	if _texts.is_empty() or _texts_locale != locale:
		_texts = _load(locale)
		_texts_locale = locale
	var entries: Variant = _texts.get(table)
	if entries is Dictionary:
		return str((entries as Dictionary).get(BattleUtils.to_id(id), ""))
	return ""


static func _load(locale: String) -> Dictionary:
	for language: String in [locale, "en"]:
		for dir: String in TEXT_DIRS:
			var path: String = dir.path_join("texts_%s.json" % language)
			if FileAccess.file_exists(path):
				var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
				if data is Dictionary:
					return data as Dictionary
	return {"moves": {}, "abilities": {}}
