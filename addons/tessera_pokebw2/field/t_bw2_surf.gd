class_name TBw2Surf
extends RefCounted
## Surf in Pokémon projects, after B2W2's field interaction (`FieldInteract_GetTileScript`:
## `CheckSurfHeightAllow` and `GameData_FindPartyPkmByMove(MOVE_SURF)`) and its script
## (`global_10000` Script_3): facing surfable water with a party Pokémon that knows Surf, interact
## asks "The water is a deep blue... Would you like to surf on it?"; Yes says "<Pokémon> used Surf!",
## plays the field move pose and cut-in ([TBw2FieldMove], `L_005C` and `PlayHMCutInEffect`) and
## starts `TSurf`. The Pokémon ridden is `MOUNT`, set as `TesseraActor.default_surf_mount`.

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
	if TesseraActor.default_surf_mount == null and ResourceLoader.exists(MOUNT):
		TesseraActor.default_surf_mount = load(MOUNT) as Texture2D


## The first Pokémon of `party` that is not an Egg and knows Surf, or null.
static func surfer(party: TParty) -> TPokemon:
	if party == null:
		return null
	for pokemon: TPokemon in party.members:
		if pokemon != null and not pokemon.egg and pokemon.knows_move(MOVE):
			return pokemon
	return null


## Whether the game lets the player surf: the flag `FLAG_CAN_SURF` (on by default), `required_flag`
## when there is one, and a Pokémon with Surf.
static func allowed(party: TParty) -> bool:
	if not TBw2Flags.can_surf():
		return false
	if not required_flag.is_empty() and not TSave.state().flag(StringName(required_flag)):
		return false
	return surfer(party) != null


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
