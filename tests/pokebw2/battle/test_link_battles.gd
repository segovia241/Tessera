extends TTest
## Battles between players on the field (`TBw2LinkBattles`, `TBw2LinkEngine`): the teams the party
## sends, the computer's team when two players team up, the sprites the other player of a duel
## shows with, and B2W2's rules on the host's simulator (no team preview, no Dynamax). The field and network flow is tried with two games in
## `~/.cache/tessera_tests/link/link.gd`.


func run() -> void:
	TGameBoot.ensure()
	_test_teams()
	_test_badge()
	await _test_engine_rules()


func _test_teams() -> void:
	var party: TParty = TParty.current()
	party.clear()
	var fainted: TPokemon = TPokemon.create("Taillow", 10)
	fainted.hp = 0
	for member: TPokemon in [TPokemon.create("Snivy", 10), fainted, TPokemon.create("Tepig", 10), TPokemon.create("Oshawott", 10), TPokemon.create("Pikachu", 10)]:
		party.add(member)
	check_eq(TBw2LinkBattles.team().split("]").size(), 5, "a duel takes the whole party")
	var three: PackedStringArray = TBw2LinkBattles.team(3).split("]")
	check(three.size() == 3 and not "]".join(three).to_lower().contains("taillow") and three[2].to_lower().begins_with("oshawott"),
		"teaming up takes the first three that can fight (%s)" % [three])
	var links: TBw2LinkBattles = TBw2LinkBattles.new()
	var foes: PackedStringArray = links.foe_team().split("]")
	check(foes.size() == 2 and foes[0].to_lower().begins_with("poochyena") and foes[1].to_lower().begins_with("shroomish") and foes[0].contains("||9|") and foes[1].contains("||9|"),
		"the computer's team when two players team up: the woods' Grunt (%s)" % [foes])
	links.free()


func _test_badge() -> void:
	var links: TBw2LinkBattles = TBw2LinkBattles.new()
	check(links.badge_scene != null, "the battling badge scene")
	var badge: Node2D = links.badge_scene.instantiate() as Node2D
	var player: AnimationPlayer = badge.get_node_or_null("AnimationPlayer") as AnimationPlayer
	var ball: Sprite2D = badge.get_node_or_null("Ball") as Sprite2D
	check(ball != null and ball.texture != null and ball.texture.get_size() == Vector2(16, 16), "a 16 pixel Poké Ball, at its own size")
	check(player != null and player.autoplay == &"wobble" and player.get_animation(&"wobble").loop_mode == Animation.LOOP_LINEAR, "that rocks in a loop")
	check(not links.is_battling(1234), "nobody is battling until the host says so")
	check(not links.is_girl(1234), "a player not heard from yet shows as Nate")
	check(not TBw2TrainerClasses.player_front_sprite(false).is_empty() and not TBw2TrainerClasses.player_front_sprite(true).is_empty(),
		"Nate's and Rosa's front sprites, for the other player of a duel")
	badge.free()
	links.free()


func _test_engine_rules() -> void:
	var team_1: String = TPokemon.create("Snivy", 10).to_packed() + "]" + TPokemon.create("Tepig", 10).to_packed()
	var team_2: String = TPokemon.create("Oshawott", 10).to_packed() + "]" + TPokemon.create("Pikachu", 10).to_packed()
	var battle: TBattleSession = TBattleSession.new(TBattleSetup.hot_seat(team_1, team_2), TBw2LinkEngine.new())
	check_eq(battle.start(), OK, "the link engine starts a battle")
	var client: TBattleLocalClient = battle.client("p1")
	for i: int in 600:
		if client.last_request != null:
			break
		battle.poll()
		await process_frame
	var request: TBattleRequest = client.last_request
	check(request != null and request.kind != TBattleRequest.Kind.TEAM_PREVIEW, "no team preview (B2W2's rules)")
	var dynamax: bool = false
	if request != null:
		for slot: TBattleRequest.ActiveSlot in request.active:
			dynamax = dynamax or slot.can_dynamax
	check(not dynamax, "no Dynamax")
	battle.close()
