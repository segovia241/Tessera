extends TTest
## The project's Mega Evolutions (`TSpeciesOverrides.mega_stones`, `resolve_item`): a Mega form of
## the project's own (Kyurem-Mega with the Charizardite X) Mega Evolves in battle with the stone, which
## still serves Charizard; a Tessera Mega moved to another stone (Charizard-Mega-X to the Venusaurite)
## Mega Evolves with that one and no longer with its old stone.

const DIR: String = "res://data/species"
const KYUREM_MEGA: Dictionary = {"new": true, "name": "Kyurem-Mega", "num": 646, "showdown": {
	"num": 646, "name": "Kyurem-Mega", "baseSpecies": "Kyurem", "forme": "Mega", "types": ["Dragon", "Ice"],
	"gender": "N", "baseStats": {"hp": 125, "atk": 150, "def": 110, "spa": 150, "spd": 110, "spe": 115},
	"abilities": {"0": "Refrigerate"}, "heightm": 3.0, "weightkg": 325.0, "color": "Gray", "eggGroups": ["Undiscovered"],
	"requiredItem": "Charizardite X"}}


func run() -> void:
	TGameBoot.ensure()
	var dir: String = ProjectSettings.globalize_path(DIR)
	var made_dir: bool = not DirAccess.dir_exists_absolute(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	_write(dir.path_join("kyuremmega.json"), KYUREM_MEGA)
	BattleDex.forget()
	var stone: BattleItem = BattleDex.get_item("charizarditex")
	check(stone != null and stone.mega_stone.get("Kyurem", "") == "Kyurem-Mega" and stone.mega_stone.get("Charizard", "") == "Charizard-Mega-X",
		"the Charizardite X knows Kyurem's Mega and keeps Charizard's (%s)" % [stone.mega_stone if stone != null else {}])
	var lines: String = _battle("Kyurem @ Charizardite X\nLevel: 50\n- Ice Beam")
	check(lines.contains("|detailschange|p1a: Kyurem|Kyurem-Mega") and lines.contains("|-mega|p1a: Kyurem|Kyurem|Charizardite X"),
		"Kyurem holding the Charizardite X Mega Evolves into Kyurem-Mega")
	check(lines.contains("Refrigerate") or lines.contains("Kyurem-Mega"), "as the project's form")
	lines = _battle("Charizard @ Charizardite X\nLevel: 50\n- Flamethrower")
	check(lines.contains("|detailschange|p1a: Charizard|Charizard-Mega-X"), "Charizard still Mega Evolves with it")
	DirAccess.remove_absolute(dir.path_join("kyuremmega.json"))
	_write(dir.path_join("charizardmegax.json"), {"required_item": "Venusaurite"})
	BattleDex.forget()
	check(BattleDex.get_species("charizardmegax").required_item == "Venusaurite", "a Tessera Mega given another stone")
	lines = _battle("Charizard @ Venusaurite\nLevel: 50\n- Flamethrower")
	check(lines.contains("|detailschange|p1a: Charizard|Charizard-Mega-X"), "Charizard Mega Evolves with the Venusaurite now")
	lines = _battle("Charizard @ Charizardite X\nLevel: 50\n- Flamethrower")
	check(not lines.contains("|detailschange|p1a: Charizard|Charizard-Mega-X"), "and no longer with the Charizardite X")
	lines = _battle("Venusaur @ Venusaurite\nLevel: 50\n- Vine Whip")
	check(lines.contains("|detailschange|p1a: Venusaur|Venusaur-Mega"), "Venusaur keeps its own Mega with the Venusaurite")
	DirAccess.remove_absolute(dir.path_join("charizardmegax.json"))
	if made_dir:
		DirAccess.remove_absolute(dir)
		DirAccess.remove_absolute(dir.get_base_dir())
	BattleDex.forget()
	check(BattleDex.get_item("charizarditex").mega_stone.size() == 1, "without the files the stone is Tessera's again")


## One turn of p1's team against a Snorlax, p1 asking to Mega Evolve; the simulator's lines.
func _battle(team: String) -> String:
	var engine: TShowdownEngine = TShowdownEngine.new()
	var lines: PackedStringArray = PackedStringArray()
	var turns: Array[int] = [0]
	engine.request.connect(func(side: String, battle_request: TBattleRequest) -> void:
		if battle_request.kind == TBattleRequest.Kind.WAIT:
			return
		if battle_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
			engine.choose(side, "team 1")
			return
		if side == "p1":
			turns[0] += 1
			engine.choose(side, "move 1 mega" if turns[0] == 1 else "move 1")
		else:
			engine.choose(side, "move 1"))
	engine.update.connect(func(events: Array[TBattleEvent]) -> void:
		for event: TBattleEvent in events:
			lines.append(event.line))
	engine.start(TShowdownEngine.SINGLES, {"p1": team, "p2": "Snorlax\nLevel: 100\n- Splash"}, "1,2,3,4")
	engine.close()
	return "\n".join(lines)


func _write(path: String, data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
