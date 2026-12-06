class_name TBw2Surf
extends RefCounted
## Surf in Pokémon projects, after B2W2's field interaction (`FieldInteract_GetTileScript`:
## `CheckSurfHeightAllow` and `GameData_FindPartyPkmByMove(MOVE_SURF)`) and its script
## (`global_10000` Script_3): facing surfable water with a party Pokémon that knows Surf, interact
## asks "The water is a deep blue... Would you like to surf on it?"; Yes says "<Pokémon> used Surf!",
## plays the field move pose and cut-in ([TBw2FieldMove], `L_005C` and `PlayHMCutInEffect`) and
## starts `TSurf`. The Pokémon ridden is `MOUNT`, set as `TesseraActor.default_surf_mount`. Who
## surfs follows the rule of every field move ([TBw2FieldMoves]): one that knows Surf, or one that
## can learn it with `FLAG_FIELD_MOVES_WITHOUT_LEARNING` on. Also from the party screen (Script_4).

const MOVE: String = "surf"
const MOUNT: String = "res://addons/tessera_pokebw2/art/emerald/field/surf_blob.png"
const KEY_ASK: StringName = &"BW2_SURF_ASK"
const KEY_USED: StringName = &"BW2_SURF_USED"

## Another game flag that must also be on before Surf can be used out of battle (a badge, for
## instance), besides `TBw2Flags.CAN_SURF`. Empty: none, as in B2W2, which asks for no badge.
static var required_flag: String = ""

static var _asking: bool = false


static func register() -> void:
	TSurf.set_asker(ask)
	TBw2FieldMoves.register_move(MOVE, party_check, party_use)
	if TesseraActor.default_surf_mount == null and ResourceLoader.exists(MOUNT):
		TesseraActor.default_surf_mount = load(MOUNT) as Texture2D


## The Pokémon of `party` that surfs ([method TBw2FieldMoves.user]), or null.
static func surfer(party: TParty) -> TPokemon:
	return TBw2FieldMoves.user(party, MOVE)


## Whether the game lets the player surf: the flag `FLAG_CAN_SURF` (on by default), `required_flag`
## when there is one, and a Pokémon with Surf.
static func allowed(party: TParty) -> bool:
	if not TBw2Flags.can_surf():
		return false
	if not required_flag.is_empty() and not TSave.state().flag(StringName(required_flag)):
		return false
	return TBw2FieldMoves.flag_allows(MOVE) and surfer(party) != null


## Why Surf cannot be used from the party screen where the player stands ("" when it can).
static func party_check(player: TesseraPlayer) -> String:
	if player.actor.swimming:
		return TBw2FieldMoves.KEY_ALREADY_SURFING
	if not TBw2Flags.can_surf() or (not required_flag.is_empty() and not TSave.state().flag(StringName(required_flag))):
		return TBw2FieldMoves.KEY_NEED_FLAG
	if not TSurf.faces_water(player.map.world, player.actor):
		return TBw2FieldMoves.KEY_CANT_USE
	return ""


## Surf chosen in the party screen with `pokemon` (Script_4): no question.
static func party_use(player: TesseraPlayer, pokemon: TPokemon) -> void:
	var owner: TBw2Surf = TBw2Surf.new()
	player.player_controller.lock(owner)
	await TBw2FieldMoves.announce(player, pokemon, MOVE)
	if is_instance_valid(player):
		player.player_controller.unlock(owner)
		await TSurf.start(player)


## The asker `TSurf` calls: asks, and surfs on Yes.
static func ask(player: TesseraPlayer) -> void:
	if _asking or player == null or not allowed(TParty.current()):
		return
	var pokemon: TPokemon = surfer(TParty.current())
	var tree: SceneTree = player.get_tree()
	var owner: TBw2Surf = TBw2Surf.new()
	_asking = true
	player.player_controller.lock(owner)
	var yes: bool = await TMessage.ask(tree, str(TranslationServer.translate(KEY_ASK)))
	if yes and is_instance_valid(player):
		await TMessage.show(tree, str(TranslationServer.translate(KEY_USED)).format({"pokemon": pokemon.display_name()}))
		if is_instance_valid(player):
			await TBw2FieldMove.use(player, pokemon)
		if is_instance_valid(player):
			player.player_controller.unlock(owner)
			await TSurf.start(player)
	if is_instance_valid(player):
		player.player_controller.unlock(owner)
	_asking = false
