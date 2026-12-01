extends TTest
## A species' forms and special data in the battle simulator, the cases the recorded Showdown
## battles (fixtures/showdown) never play: the forms an ability brings on in battle (Aegislash,
## Castform, Cherrim, Darmanitan and Galarian Darmanitan, Eiscue, Mimikyu, Minior, Palafin,
## Wishiwashi, Zygarde), and beside them Shedinja's 1 HP, a Mega Evolution, Arceus' plate, Zacian's
## sword, Gigantamax and both Nidoran. Each battle is played to its end with the random AI after the
## first choice; the log must show what the games do.

## [what, p1's team, p2's team, p1's first choice, what the log must hold]
const CASES: Array[Array] = [
	["Shedinja has 1 HP", "Shedinja\nLevel: 50\n- Shadow Sneak", "Magikarp\nLevel: 1\n- Splash", "move 1", "Shedinja, L50|1/1"],
	["Aegislash changes stance", "Aegislash\nLevel: 50\nAbility: Stance Change\n- Shadow Sneak", "Snorlax\nLevel: 50\n- Rest", "move 1", "|Aegislash-Blade|"],
	["Castform in rain", "Castform\nLevel: 50\nAbility: Forecast\n- Rain Dance", "Snorlax\nLevel: 50\n- Rest", "move 1", "Castform-Rainy"],
	["Cherrim in sun", "Cherrim\nLevel: 50\nAbility: Flower Gift\n- Sunny Day", "Snorlax\nLevel: 50\n- Rest", "move 1", "Cherrim-Sunshine"],
	["Darmanitan's Zen Mode", "Darmanitan\nLevel: 50\nAbility: Zen Mode\n- Flare Blitz", "Snorlax\nLevel: 50\n- Seismic Toss", "move 1", "|Darmanitan-Zen|"],
	["Galarian Darmanitan's Zen Mode", "Darmanitan-Galar\nLevel: 50\nAbility: Zen Mode\n- Splash", "Snorlax\nLevel: 50\n- Seismic Toss", "move 1", "|Darmanitan-Galar-Zen|"],
	["Eiscue's Ice Face", "Eiscue\nLevel: 50\nAbility: Ice Face\n- Splash", "Snorlax\nLevel: 50\n- Tackle", "move 1", "Eiscue-Noice"],
	["Mimikyu's Disguise", "Mimikyu\nLevel: 50\nAbility: Disguise\n- Splash", "Snorlax\nLevel: 50\n- Tackle", "move 1", "Mimikyu-Busted"],
	["Minior's Shields Down", "Minior\nLevel: 50\nAbility: Shields Down\n- Splash", "Snorlax\nLevel: 50\n- Rest", "move 1", "Minior-Meteor"],
	["Palafin's Zero to Hero", "Palafin\nLevel: 50\nAbility: Zero to Hero\n- Splash\n\nMagikarp\nLevel: 1\n- Splash", "Snorlax\nLevel: 50\n- Rest", "switch 2", "Palafin-Hero"],
	["Wishiwashi's Schooling", "Wishiwashi\nLevel: 50\nAbility: Schooling\n- Splash", "Snorlax\nLevel: 50\n- Rest", "move 1", "|Wishiwashi-School|"],
	["Zygarde's Power Construct", "Zygarde\nLevel: 50\nAbility: Power Construct\n- Thousand Arrows", "Snorlax\nLevel: 50\n- Seismic Toss", "move 1", "Zygarde-Complete"],
	["Charizard Mega Evolves", "Charizard @ Charizardite X\nLevel: 50\n- Flare Blitz", "Snorlax\nLevel: 50\n- Rest", "move 1 mega", "Charizard-Mega-X"],
	["Arceus with a plate is Fire", "Arceus @ Flame Plate\nLevel: 50\nAbility: Multitype\n- Judgment", "Snorlax\nLevel: 50\n- Rest", "move 1", "typechange|Fire"],
	["Zacian with its sword", "Zacian @ Rusted Sword\nLevel: 50\n- Play Rough", "Snorlax\nLevel: 50\n- Rest", "move 1", "Zacian-Crowned"],
	["Gigantamax Charizard", "Charizard\nLevel: 50\nGigantamax: Yes\n- Flare Blitz", "Snorlax\nLevel: 50\n- Rest", "move 1 dynamax", "G-Max Wildfire"],
	["Nidoran-F and Nidoran-M", "Nidoran-F\nLevel: 50\n- Scratch", "Nidoran-M\nLevel: 50\n- Scratch", "move 1", "Nidoran-M"],
]


func run() -> void:
	TGameBoot.ensure()
	for case: Array in CASES:
		var log_text: String = _battle(str(case[1]), str(case[2]), str(case[3]))
		var trouble: String = ""
		for line: String in log_text.split("\n"):
			if line.begins_with("|error|"):
				trouble = line
				break
		check(log_text.contains(str(case[4])) and trouble.is_empty() and log_text.contains("|win|"),
			"%s (%s)" % [case[0], trouble if not trouble.is_empty() else ("no end" if not log_text.contains("|win|") else "")])


func _battle(team_1: String, team_2: String, first_choice: String) -> String:
	var engine: TShowdownEngine = TShowdownEngine.new()
	var lines: PackedStringArray = PackedStringArray()
	var chosen: Array[bool] = [false]
	engine.request.connect(func(side: String, request: TBattleRequest) -> void:
		if request.is_wait():
			return
		var choice: String = ""
		if side == "p1" and not chosen[0] and request.kind == TBattleRequest.Kind.MOVE:
			choice = first_choice
			chosen[0] = true
		else:
			choice = TShowdownRandomAI.new("1,2,3,4").choose(request)
		if not choice.is_empty():
			engine.choose(side, choice))
	engine.update.connect(func(events: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in events:
			lines.append(event.line))
	engine.choice_rejected.connect(func(side: String, message: String) -> void: lines.append("|error|%s %s" % [side, message]))
	engine.start(TShowdownEngine.SINGLES, {"p1": team_1, "p2": team_2}, "1,2,3,4")
	engine.close()
	return "\n".join(lines)
