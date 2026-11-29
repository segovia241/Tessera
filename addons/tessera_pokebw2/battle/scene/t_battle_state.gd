class_name TBattleState
extends RefCounted
## The battle as one side sees it, rebuilt from its event stream: who is on the field, HP, status,
## stat stages, mechanics used, weather and terrain. The presenter applies each event when it plays
## it, so the views always show the state of the event being shown.

class Mon:
	extends RefCounted
	var key: String = ""
	var side: String = ""
	var name: String = ""
	var species: String = ""
	var display_species: String = ""
	var level: int = 100
	var gender: String = ""
	var shiny: bool = false
	var hp: int = 0
	var max_hp: int = 0
	var status: String = ""
	var fainted: bool = false
	var boosts: Dictionary[String, int] = {}
	var tera_type: String = ""
	var dynamaxed: bool = false
	var mega: bool = false
	var position: String = ""
	## The ability and held item, once the battle has shown them ("" while unknown; `item_known`
	## tells a known "no item" from an unknown one).
	var ability: String = ""
	var item: String = ""
	var item_known: bool = false

	func hp_ratio() -> float:
		return clampf(float(hp) / float(max_hp), 0.0, 1.0) if max_hp > 0 else 0.0

	func species_id() -> String:
		return TBattleSpriteProvider.to_id(display_species if not display_species.is_empty() else species)

	func set_details(details: String) -> void:
		var parts: PackedStringArray = details.split(", ")
		species = parts[0]
		display_species = species
		level = 100
		gender = ""
		shiny = false
		for i: int in range(1, parts.size()):
			var part: String = parts[i]
			if part.begins_with("L") and part.substr(1).is_valid_int():
				level = int(part.substr(1))
			elif part == "M" or part == "F":
				gender = part
			elif part == "shiny":
				shiny = true
			elif part.begins_with("tera:"):
				tera_type = part.substr(5)

	func set_condition(condition: String) -> void:
		var parts: PackedStringArray = condition.split(" ")
		var hp_parts: PackedStringArray = parts[0].split("/")
		hp = int(hp_parts[0])
		if hp_parts.size() > 1:
			max_hp = int(hp_parts[1])
		var tail: String = parts[1] if parts.size() > 1 else ""
		fainted = tail == "fnt"
		status = "" if tail == "fnt" else tail


var viewer: String = "p1"
var active_per_side: int = 1
var players: Dictionary[String, String] = {}
var mons: Dictionary[String, Mon] = {}
var active: Dictionary[String, Mon] = {}
var weather: String = ""
var terrain: String = ""
var turn: int = 0
var winner: String = ""
var ended: bool = false


func _init(viewer_side: String = "p1") -> void:
	viewer = viewer_side


func is_own(side: String) -> bool:
	return side == viewer


func mon_at(position: String) -> Mon:
	return active.get(position, null)


func mon_of(ident: String) -> Mon:
	if ident.is_empty():
		return null
	var position: String = position_of(ident)
	if position.length() > 2 and active.has(position):
		var at: Mon = active[position]
		if at.key == key_of(ident):
			return at
	return mons.get(key_of(ident), null)


## Notes what an event gives away of a Pokémon: its ability (an `-ability` line or an effect
## "[from] ability: …") and its item (`-item`, `-enditem`, an effect "[from] item: …").
## The Pokémon whose ability a line shows (`-ability`, or `[from] ability: ...`), the one its pop-up
## is for and the one whose ability the info screen then knows: in lines whose `[of]` is the
## ability's holder (Rough Skin's damage, Static's paralysis, Sand Stream's weather) that one,
## otherwise the line's own Pokémon (Volt Absorb's healing, whose `[of]` is the attacker).
static func ability_holder(event: TBattleEvent) -> String:
	if event.type != "-ability" and not event.of.is_empty() and event.type in ABILITY_OF_LINES:
		return event.of
	return event.actor


## Lines whose `[of]` is the Pokémon whose ability caused them.
const ABILITY_OF_LINES: PackedStringArray = ["-damage", "-unboost", "-status", "-start", "-item", "-enditem", "-weather", "-fieldstart", "-sidestart", "-curestatus"]


func reveal(event: TBattleEvent) -> void:
	if event.type == "-ability":
		var shown: Mon = mon_of(event.actor)
		if shown != null:
			shown.ability = event.arg(1)
	elif event.type == "-item":
		var holder: Mon = mon_of(event.actor)
		if holder != null:
			holder.item = event.arg(1)
			holder.item_known = true
	elif event.type == "-enditem":
		var loser: Mon = mon_of(event.actor)
		if loser != null:
			loser.item = ""
			loser.item_known = true
	if event.from.begins_with("ability:"):
		var holder: Mon = mon_of(ability_holder(event))
		if holder != null:
			holder.ability = effect_name(event.from)
	elif event.from.begins_with("item:"):
		var owner: Mon = mon_of(event.of if not event.of.is_empty() else event.actor)
		if owner != null and event.type != "-enditem":
			owner.item = effect_name(event.from)
			owner.item_known = true


func apply(event: TBattleEvent) -> Mon:
	match event.type:
		"gametype":
			match event.arg(0):
				"doubles":
					active_per_side = 2
				"triples":
					active_per_side = 3
				_:
					active_per_side = 1
		"player":
			if not event.arg(1).is_empty():
				players[event.arg(0)] = event.arg(1)
		"switch", "drag", "replace":
			return _switch_in(event)
		"detailschange":
			var changed: Mon = mon_of(event.actor)
			if changed != null:
				var tera: String = changed.tera_type
				changed.set_details(event.arg(1))
				if changed.tera_type.is_empty():
					changed.tera_type = tera
				if event.arg(1).contains("-Mega") or event.arg(1).contains("-Primal"):
					changed.mega = true
			return changed
		"-formechange":
			var formed: Mon = mon_of(event.actor)
			if formed != null:
				formed.display_species = event.arg(1).split(", ")[0]
			return formed
		"-transform":
			var transformed: Mon = mon_of(event.actor)
			var into: Mon = mon_of(event.arg(1))
			if transformed != null and into != null:
				transformed.display_species = into.display_species
			return transformed
		"-damage", "-heal", "-sethp":
			var hurt: Mon = mon_of(event.actor)
			if hurt != null and not event.arg(1).is_empty():
				hurt.set_condition(event.arg(1))
			return hurt
		"faint":
			var fainted: Mon = mon_of(event.actor)
			if fainted != null:
				fainted.fainted = true
				fainted.hp = 0
				fainted.status = ""
			return fainted
		"-status":
			var sick: Mon = mon_of(event.actor)
			if sick != null:
				sick.status = event.arg(1)
			return sick
		"-curestatus":
			var cured: Mon = mon_of(event.actor)
			if cured != null:
				cured.status = ""
			return cured
		"-cureteam":
			var team_side: String = event.actor_side()
			for mon: Mon in mons.values():
				if mon.side == team_side:
					mon.status = ""
		"-boost", "-unboost":
			var boosted: Mon = mon_of(event.actor)
			if boosted != null:
				var amount: int = int(event.arg(2, "1")) * (1 if event.type == "-boost" else -1)
				var stat: String = event.arg(1)
				boosted.boosts[stat] = clampi(boosted.boosts.get(stat, 0) + amount, -6, 6)
			return boosted
		"-setboost":
			var set_mon: Mon = mon_of(event.actor)
			if set_mon != null:
				set_mon.boosts[event.arg(1)] = int(event.arg(2, "0"))
			return set_mon
		"-clearboost", "-clearallboost":
			if event.type == "-clearallboost":
				for mon: Mon in active.values():
					mon.boosts.clear()
				return null
			var cleared: Mon = mon_of(event.actor)
			if cleared != null:
				cleared.boosts.clear()
			return cleared
		"-clearnegativeboost":
			var lowered: Mon = mon_of(event.actor)
			if lowered != null:
				for stat: String in lowered.boosts.keys():
					if lowered.boosts[stat] < 0:
						lowered.boosts[stat] = 0
			return lowered
		"-terastallize":
			var tera_mon: Mon = mon_of(event.actor)
			if tera_mon != null:
				tera_mon.tera_type = event.arg(1)
			return tera_mon
		"-mega", "-primal", "-burst":
			var mega_mon: Mon = mon_of(event.actor)
			if mega_mon != null:
				mega_mon.mega = true
			return mega_mon
		"-start", "-end":
			var effect_mon: Mon = mon_of(event.actor)
			if effect_mon != null and effect_name(event.arg(1)) == "Dynamax":
				effect_mon.dynamaxed = event.type == "-start"
			return effect_mon
		"-weather":
			weather = "" if event.arg(0) == "none" else event.arg(0)
		"-fieldstart":
			var field: String = effect_name(event.arg(0))
			if field.ends_with("Terrain"):
				terrain = field
		"-fieldend":
			if effect_name(event.arg(0)) == terrain:
				terrain = ""
		"turn":
			turn = int(event.arg(0))
		"win":
			winner = event.arg(0)
			ended = true
		"tie":
			ended = true
	return null


func _switch_in(event: TBattleEvent) -> Mon:
	var position: String = position_of(event.actor)
	var key: String = key_of(event.actor)
	var previous: Mon = active.get(position, null)
	if previous != null and previous.key != key:
		previous.position = ""
		previous.dynamaxed = false
		previous.boosts.clear()
	var mon: Mon = mons.get(key, null)
	if mon == null:
		mon = Mon.new()
		mon.key = key
		mon.side = event.actor_side()
		mon.name = event.actor_name()
		mons[key] = mon
	mon.set_details(event.arg(1))
	if not event.arg(2).is_empty():
		mon.set_condition(event.arg(2))
	mon.fainted = false
	mon.position = position
	active[position] = mon
	return mon


static func position_of(ident: String) -> String:
	var colon: int = ident.find(":")
	return ident.substr(0, colon) if colon >= 0 else ident


static func key_of(ident: String) -> String:
	var colon: int = ident.find(": ")
	if colon < 0:
		return ident
	return ident.substr(0, 2) + ident.substr(colon)


static func effect_name(text: String) -> String:
	var colon: int = text.find(": ")
	return text.substr(colon + 2) if colon >= 0 else text
