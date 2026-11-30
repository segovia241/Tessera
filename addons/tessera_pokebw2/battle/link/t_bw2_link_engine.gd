class_name TBw2LinkEngine
extends TShowdownEngine
## The host's simulator for battles between players (`TBw2LinkBattles` gives it to `TBattleNet` as
## its `backend_factory`): Showdown's with Black 2 / White 2's rules, as the wild and trainer
## battles (`TBw2WildEngine.RULES`): no team preview, no Terastallization and no Dynamax. Mega
## Evolution and Z-Moves stay possible only through items B2W2 does not have.


func start(battle_format: String, teams: Dictionary[String, String], seed_text: String = "", options: Dictionary = {}) -> void:
	var adjusted: Dictionary = options.duplicate(true)
	var rules: PackedStringArray = PackedStringArray(adjusted.get("rules", PackedStringArray()))
	for rule: String in TBw2WildEngine.RULES:
		if not rules.has(rule):
			rules.append(rule)
	adjusted["rules"] = rules
	adjusted["dynamax"] = false
	super.start(battle_format, teams, seed_text, adjusted)
