class_name TBw2EvolutionScreen
extends TGameScreen
## The evolution scene (B2W2's): on a dark background the Pokémon, "What? X is evolving!", then it
## flashes white between its old and new shapes, faster and faster, for `SECONDS`; B stops it
## ("Huh? X stopped evolving!"). Evolved: its new look, its cry, "Congratulations! Your X evolved
## into Y!" and the moves it learned. Built in code and put on the screens' stack, so the message
## box shows over it, from the field or over the bag.

const SECONDS: float = 4.0
const SPRITE_PROVIDER: String = "res://addons/tessera_pokebw2/battle/scene/sprite_provider.tres"
const BACKGROUND: Color = Color(0.05, 0.06, 0.1)
const WHITE: Color = Color(8, 8, 8, 1)

var pokemon: TPokemon = null
var into: String = ""
var evolved: bool = false
var cancelled: bool = false
var sprite: TextureRect = null
var _animating: bool = false
var _old_texture: Texture2D = null
var _new_texture: Texture2D = null
var _old_tint: Color = Color.WHITE
var _new_tint: Color = Color.WHITE


## Plays the evolution of `who` into `target`. True when it evolved (B can stop it, unless
## `can_cancel` is false).
static func play(tree: SceneTree, who: TPokemon, target: String, can_cancel: bool = true) -> bool:
	var screen: TBw2EvolutionScreen = TBw2EvolutionScreen.new()
	screen.pokemon = who
	screen.into = target
	screen.opaque = true
	screen.close_on_cancel = false
	screen.set_meta(&"can_cancel", can_cancel)
	TGameScreens.push(tree, screen, &"bw2_evolution")
	await screen.run()
	return screen.evolved


func _opened() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = BACKGROUND
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	sprite = TextureRect.new()
	sprite.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	sprite.set_anchors_preset(Control.PRESET_FULL_RECT)
	sprite.offset_bottom = -size.y * 0.25
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	var provider: TBattleSpriteProvider = load(SPRITE_PROVIDER) as TBattleSpriteProvider
	if provider != null:
		_old_texture = provider.still(pokemon.species, false, pokemon.shiny, pokemon.gender == "F")
		_new_texture = provider.still(into, false, pokemon.shiny, pokemon.gender == "F")
		_old_tint = provider.tint(BattleUtils.to_id(pokemon.species), _old_texture)
		_new_tint = provider.tint(BattleUtils.to_id(into), _new_texture)
	sprite.texture = _old_texture
	sprite.self_modulate = _old_tint


func run() -> void:
	var tree: SceneTree = get_tree()
	var old_name: String = pokemon.display_name()
	TBw2Cries.play(pokemon.species)
	await TMessage.show(tree, tr(&"BW2_EVOLUTION_START").format({"pokemon": old_name}))
	_animating = true
	var elapsed: float = 0.0
	var showing_new: bool = false
	var switch_in: float = 0.6
	sprite.modulate = WHITE
	while elapsed < SECONDS and not cancelled:
		await tree.process_frame
		var step: float = get_process_delta_time()
		elapsed += step
		switch_in -= step
		if switch_in <= 0.0:
			showing_new = not showing_new
			sprite.texture = _new_texture if showing_new else _old_texture
			switch_in = lerpf(0.6, 0.06, elapsed / SECONDS)
	_animating = false
	if cancelled:
		sprite.texture = _old_texture
		sprite.self_modulate = _old_tint
		sprite.modulate = Color.WHITE
		await TMessage.show(tree, tr(&"BW2_EVOLUTION_STOPPED").format({"pokemon": old_name}))
	else:
		var learned: PackedStringArray = TBw2Evolution.evolve(pokemon, into)
		evolved = true
		sprite.texture = _new_texture
		sprite.self_modulate = _new_tint
		var fade: Tween = create_tween()
		fade.tween_property(sprite, "modulate", Color.WHITE, 0.5)
		await fade.finished
		TBw2Cries.play(pokemon.species)
		await TMessage.show(tree, tr(&"BW2_EVOLUTION_DONE").format({"pokemon": old_name, "species": pokemon.species_name()}))
		for move: String in learned:
			var data: BattleMove = BattleDex.get_move(move)
			await TMessage.show(tree, tr(&"BW2_EVOLUTION_LEARNED").format({"pokemon": pokemon.display_name(), "move": data.name if data != null else move}))
		TParty.current().changed.emit()
	close(evolved)


func _action(action_name: StringName) -> bool:
	if _animating and action_name == &"cancel" and bool(get_meta(&"can_cancel", true)):
		cancelled = true
	return true
