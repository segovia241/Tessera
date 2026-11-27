class_name TBw2MoveLearning
extends RefCounted
## Learning a move outside the battle's own messages, as B2W2's move learning (`move_learning`
## texts): with room it is learned; with four moves, "X wants to learn the move Y. However, X
## already knows four moves. Should a move be deleted and replaced with Y?" with FORGET / KEEP OLD
## MOVES; FORGET opens the summary in its forget mode (`forget_move`), and the move picked goes ("1,
## 2, and... ... ... Ta-da! X forgot how to use Z. And... X learned how to use Y!"); keeping, or
## backing out of the summary, asks "Give up on learning the move Y?" (Yes: "X did not learn Y.").

const SUMMARY_SCREEN: StringName = &"summary"


## Teaches `move` to `pokemon` with the messages and choices; true when it was learned.
static func learn(tree: SceneTree, pokemon: TPokemon, move: String) -> bool:
	var move_id: String = BattleUtils.to_id(move)
	if pokemon == null or move_id.is_empty() or pokemon.knows_move(move_id):
		return false
	var values: Dictionary = {"pokemon": pokemon.display_name(), "move": move_name(move_id)}
	if pokemon.moves.size() < TPokemon.MAX_MOVES:
		pokemon.learn_move(move_id)
		await TMessage.show(tree, _text(&"BW2_MOVE_LEARNED", values))
		return true
	while true:
		await TMessage.show(tree, _text(&"BW2_MOVE_WANTS_TO_LEARN", values))
		await TMessage.show(tree, _text(&"BW2_MOVE_ALREADY_FOUR", values))
		var answer: int = await TMessage.choose(tree, _text(&"BW2_MOVE_DELETE_ASK", values),
			PackedStringArray([&"BW2_MOVE_CHOICE_FORGET", &"BW2_MOVE_CHOICE_KEEP"]), 0, 1)
		if answer == 0:
			var slot: int = await pick_forgotten(tree, pokemon, move_id)
			if slot >= 0 and slot < TPokemon.MAX_MOVES:
				var forgotten: Dictionary = {"pokemon": values["pokemon"], "move": pokemon.move_name(slot)}
				await TMessage.show(tree, _text(&"BW2_MOVE_POOF", forgotten))
				await TMessage.show(tree, _text(&"BW2_MOVE_FORGOT", forgotten))
				await TMessage.show(tree, _text(&"BW2_MOVE_AND", forgotten))
				pokemon.learn_move(move_id, slot)
				await TMessage.show(tree, _text(&"BW2_MOVE_LEARNED_HOW", values))
				return true
		if await TMessage.ask(tree, _text(&"BW2_MOVE_GIVE_UP", values)):
			await TMessage.show(tree, _text(&"BW2_MOVE_DID_NOT_LEARN", values))
			return false
	return false


## The summary in its forget mode; the index of the move picked, `TPokemon.MAX_MOVES` for the new
## one, or -1.
static func pick_forgotten(tree: SceneTree, pokemon: TPokemon, move_id: String) -> int:
	if not TGameScreens.has(SUMMARY_SCREEN):
		return -1
	var screen: TGameScreen = TGameScreens.open(tree, SUMMARY_SCREEN, {"pokemon": [pokemon], "forget_move": move_id})
	if screen == null:
		return -1
	var result: Variant = await screen.closed
	return int(result) if result is int else -1


static func move_name(move_id: String) -> String:
	var entry: BattleMove = BattleDex.get_move(move_id)
	return entry.name if entry != null else move_id


static func _text(key: StringName, values: Dictionary) -> String:
	return str(TranslationServer.translate(key)).format(values)
