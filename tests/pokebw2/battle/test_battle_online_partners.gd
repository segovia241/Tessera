extends TTest
## A real online team battle between two games on this machine: two Godot processes run
## scene_lib/capture_net_battle.gd with mode=partners over ENet. The host is partner a, the guest
## partner b, and the host's computer player (TShowdownEngine, TBattleRandomAI) is the opponent.
## Each game plays its seat through its own battle scene. Checks from what each process prints:
## same winner on both, each human only ever chose for its own slots and its own Pokémon, each sees
## exact HP for its whole side (its ally's too) and only percentages for the computer's, and the
## party menu lists the partner's Pokémon as not choosable.

const SCRIPT: String = "res://tests/pokebw2/battle/scene_lib/capture_net_battle.gd"

var _lines: Dictionary[String, PackedStringArray] = {}


func run() -> void:
	time_limit = 300.0
	OS.set_environment("TESSERA_NET_TRACE", "1")
	var port: int = 28700 + OS.get_process_id() % 1000
	var host: Dictionary = _launch("host", port)
	await create_timer(2.0).timeout
	var guest: Dictionary = _launch("guest", port)
	var waited: float = 0.0
	while (OS.is_process_running(int(host.get("pid", -1))) or OS.is_process_running(int(guest.get("pid", -1)))) and waited < 240.0:
		_read("host", host)
		_read("guest", guest)
		await create_timer(0.2).timeout
		waited += 0.2
	_read("host", host)
	_read("guest", guest)
	var host_end: String = _first("host", "[net-end]")
	var guest_end: String = _first("guest", "[net-end]")
	check(not host_end.is_empty() and not guest_end.is_empty(), "both games finish the team battle (%s / %s)" % [host_end, guest_end])
	var winner: String = host_end.get_slice("winner=", 1).get_slice(" reason", 0)
	check_eq(winner, guest_end.get_slice("winner=", 1).get_slice(" reason", 0), "both see the same winner")
	check(winner == "Nate & Rosa" or winner == "Colress", "the team or the computer wins (%s)" % winner)
	_check_choices("host", "p1a")
	_check_choices("guest", "p1b")
	_check_privacy("host", "a")
	_check_privacy("guest", "b")
	var party: String = _first("guest", "[net-party]")
	check(not party.is_empty(), "the guest opened its party menu")
	if not party.is_empty():
		check(party.get_slice("choosable=", 1).get_slice(" ", 0).to_int() > 0, "party: own Pokémon are choosable (%s)" % party)
		check(party.get_slice("partner_members=", 1).to_int() > 0, "party: the partner's Pokémon are listed (%s)" % party)


func _launch(role: String, port: int) -> Dictionary:
	var info: Dictionary = OS.execute_with_pipe(OS.get_executable_path(),
		["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", SCRIPT, "--", "role=" + role, "port=%d" % port, "mode=partners"], false)
	check(int(info.get("pid", -1)) > 0, "%s game starts" % role)
	_lines[role] = PackedStringArray()
	return info


func _read(role: String, info: Dictionary) -> void:
	var pipe: FileAccess = info.get("stdio")
	if pipe == null:
		return
	var chunk: PackedByteArray = pipe.get_buffer(65536)
	if chunk.is_empty():
		return
	for line: String in chunk.get_string_from_utf8().split("\n"):
		if line.begins_with("[net"):
			_lines[role].append(line.strip_edges())


func _first(role: String, prefix: String) -> String:
	for line: String in _lines[role]:
		if line.begins_with(prefix):
			return line
	return ""


func _check_choices(role: String, seat: String) -> void:
	var count: int = 0
	var foreign: PackedStringArray = PackedStringArray()
	for line: String in _lines[role]:
		if not line.begins_with("[net-choice]"):
			continue
		count += 1
		if not line.contains("seat=" + seat) or not line.contains(" own=1 "):
			foreign.append(line)
	check(count > 2, "%s made its choices (%d)" % [role, count])
	check(foreign.is_empty(), "%s only ever chose for its own slots and Pokémon (%s)" % [role, ", ".join(foreign.slice(0, 2))])


func _hp_of(event: String) -> String:
	for part: String in event.split("|"):
		if part.contains("/") or part.ends_with(" fnt") or part == "0":
			return part.get_slice(" ", 0)
	return ""


func _check_privacy(role: String, letter: String) -> void:
	var ally_exact: int = 0
	var own_exact: int = 0
	var leaks: PackedStringArray = PackedStringArray()
	for line: String in _lines[role]:
		if not line.begins_with("[net-line]"):
			continue
		var event: String = line.substr(line.find("|"))
		var hp: String = _hp_of(event)
		if hp.is_empty() or hp == "0":
			continue
		var actor: String = event.get_slice("|", 2)
		var exact: bool = not hp.ends_with("/100")
		if actor.begins_with("p1"):
			if exact and actor.substr(2, 1) == letter:
				own_exact += 1
			elif exact:
				ally_exact += 1
		elif exact:
			leaks.append(event)
	check(own_exact > 0, "%s gets its own slot's exact HP (%d lines)" % [role, own_exact])
	check(ally_exact > 0, "%s gets its ally's exact HP (%d lines)" % [role, ally_exact])
	check(leaks.is_empty(), "%s only gets percentages for the computer's side (%s)" % [role, ", ".join(leaks.slice(0, 3))])
