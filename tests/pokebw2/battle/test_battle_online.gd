extends TTest
## Real online battles (singles, then doubles) between two games on this machine: two Godot processes run
## scene_lib/capture_net_battle.gd over ENet, the host challenges and runs TShowdownEngine, each
## game plays its seat through its battle scene. Checks from what each process prints: the battle
## ends with the same winner on both, each side gets its own Pokémon's exact HP and only
## percentages for the other side's, and each sees the same HP as the other at the same moment.

const SCRIPT: String = "res://tests/pokebw2/battle/scene_lib/capture_net_battle.gd"

var _lines: Dictionary[String, PackedStringArray] = {}


func run() -> void:
	time_limit = 420.0
	OS.set_environment("TESSERA_NET_TRACE", "1")
	var port: int = 27700 + OS.get_process_id() % 1000
	for battle_format: String in ["singles", "doubles"]:
		await _battle(battle_format, port)
		port += 1


func _battle(battle_format: String, port: int) -> void:
	var host: Dictionary = _launch("host", port, battle_format)
	await create_timer(2.0).timeout
	var guest: Dictionary = _launch("guest", port, battle_format)
	var waited: float = 0.0
	while (OS.is_process_running(int(host.get("pid", -1))) or OS.is_process_running(int(guest.get("pid", -1)))) and waited < 200.0:
		_read("host", host)
		_read("guest", guest)
		await create_timer(0.2).timeout
		waited += 0.2
	_read("host", host)
	_read("guest", guest)
	var host_end: String = _first("host", "[net-end]")
	var guest_end: String = _first("guest", "[net-end]")
	check(not host_end.is_empty() and not guest_end.is_empty(), "%s: both games finish the battle (%s / %s)" % [battle_format, host_end, guest_end])
	check_eq(host_end.get_slice("winner=", 1).get_slice(" ", 0), guest_end.get_slice("winner=", 1).get_slice(" ", 0), "%s: both see the same winner" % battle_format)
	_check_privacy("host", "p1")
	_check_privacy("guest", "p2")
	_check_same_hp()


func _launch(role: String, port: int, battle_format: String) -> Dictionary:
	var info: Dictionary = OS.execute_with_pipe(OS.get_executable_path(),
		["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", SCRIPT, "--", "role=" + role, "port=%d" % port, "format=" + battle_format], false)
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


func _hp_of(line: String) -> String:
	var parts: PackedStringArray = line.split("|")
	for part: String in parts:
		if part.contains("/") or part.ends_with(" fnt") or part == "0":
			return part.get_slice(" ", 0)
	return ""


func _check_privacy(role: String, own: String) -> void:
	var own_exact: int = 0
	var leaks: PackedStringArray = PackedStringArray()
	for line: String in _lines[role]:
		if not line.begins_with("[net-line]"):
			continue
		var event: String = line.substr(line.find("|"))
		var hp: String = _hp_of(event)
		if hp.is_empty() or hp == "0":
			continue
		var side: String = event.get_slice("|", 2).substr(0, 2)
		if side == own:
			if not hp.ends_with("/100"):
				own_exact += 1
		elif not hp.ends_with("/100"):
			leaks.append(event)
	check(own_exact > 0, "%s gets its own Pokémon's exact HP (%d lines)" % [role, own_exact])
	check(leaks.is_empty(), "%s only gets percentages for the other side (%s)" % [role, ", ".join(leaks.slice(0, 3))])


func _check_same_hp() -> void:
	var host_hp: Array[String] = []
	var guest_hp: Array[String] = []
	for line: String in _lines["host"]:
		if line.begins_with("[net-line]") and (line.contains("|p1a:") or line.contains("|p1b:")) and line.contains("|-damage|"):
			host_hp.append(_hp_of(line.substr(line.find("|"))))
	for line: String in _lines["guest"]:
		if line.begins_with("[net-line]") and (line.contains("|p1a:") or line.contains("|p1b:")) and line.contains("|-damage|"):
			guest_hp.append(_hp_of(line.substr(line.find("|"))))
	var matches: bool = host_hp.size() == guest_hp.size() and not host_hp.is_empty()
	for i: int in mini(host_hp.size(), guest_hp.size()):
		if host_hp[i] == "0" or guest_hp[i] == "0":
			continue
		var exact: PackedStringArray = host_hp[i].split("/")
		if exact.size() < 2:
			matches = false
			continue
		var shown: int = guest_hp[i].get_slice("/", 0).to_int()
		var percent: int = ceili(100.0 * exact[0].to_float() / maxf(1.0, exact[1].to_float()))
		matches = matches and shown == percent
	check(matches, "the guest sees the host's damage as the same HP in percent (%s / %s)" % [", ".join(host_hp), ", ".join(guest_hp)])
