class_name TFollowersScript
extends RefCounted
## The script commands of the companion, after Black 2 / White 2's pair_sys commands:
## `actorpairset(object, persistent = TRUE, trainer)` (ActorPairSet), `actorpairend(direction)`
## (ActorPairEnd; without a direction the companion moves again as it did before),
## `actorpairsetmoveenable(TRUE or FALSE)` (ActorPairSetMoveEnable) and
## `actorpairgettrid(variable)` (ActorPairGetTrID). The capitalized spellings (`ActorPairSet`...) are
## registered too (Black 2 / White 2 names).

const NAMES: Dictionary[String, String] = {"actorpairset": "ActorPairSet", "actorpairend": "ActorPairEnd",
	"actorpairsetmoveenable": "ActorPairSetMoveEnable", "actorpairgettrid": "ActorPairGetTrID"}


static func register() -> void:
	var handlers: Dictionary[String, Callable] = {"actorpairset": pair_set, "actorpairend": pair_end,
		"actorpairsetmoveenable": pair_set_move_enable, "actorpairgettrid": pair_get_trainer}
	for command: String in handlers:
		TScript.register(command, handlers[command])
		TScript.register(NAMES[command], handlers[command])


static func followers_of(ctx: TScriptContext) -> TFollowers:
	var found: TFollowers = TFollowers.of(ctx.map)
	if found == null:
		found = TFollowers.attach(ctx.map)
	if found == null:
		ctx.fail("the map has no player to follow")
	return found


static func pair_set(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var node: TesseraActor = TScriptCommands.object_of(ctx, TScriptCommands.arg(a, 0))
	var line: TFollowers = followers_of(ctx) if node != null else null
	if line == null:
		return null
	var persistent: bool = TScript.value(TScriptCommands.arg(a, 1, "1")) != 0
	if not line.pair_set(node, persistent, TScriptCommands.arg(a, 2)):
		ctx.fail("a companion already follows the player, or '%s' cannot follow" % TScriptCommands.arg(a, 0))
	return null


static func pair_end(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var line: TFollowers = followers_of(ctx)
	if line == null:
		return null
	var facing: int = TDir.NONE
	if not TScriptCommands.arg(a, 0).is_empty():
		facing = TScript.value(TScriptCommands.arg(a, 0))
	line.pair_end(facing)
	return null


static func pair_set_move_enable(ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var line: TFollowers = followers_of(ctx)
	if line != null:
		line.pair_set_move_enable(TScript.value(TScriptCommands.arg(a, 0, "1")) != 0)
	return null


static func pair_get_trainer(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var trainer: String = TFollowers.pair_trainer()
	var number: int = 0
	if trainer.is_valid_int():
		number = trainer.to_int()
	elif TScript.has_constant(trainer):
		number = TScript.constant(trainer)
	TScript.set_var(TScriptCommands.arg(a, 0, "VAR_RESULT"), number)
	return null
