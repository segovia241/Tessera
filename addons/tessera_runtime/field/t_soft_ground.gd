class_name TSoftGround
extends Resource
## How one behavior of soft ground looks and walks (deep snow, mud, deep sand): how deep characters
## sink into it, how much slower they walk on it, the footprints they leave and the splash of each
## step. A game lists them in a `TSoftGrounds` resource. The sinking is drawn by `TesseraActor`, the
## speed is the world's (`TWorld.step_rate`), the footprints and splashes are step effects
## (`TStepEffects`, `TStepEffectSprite`).
##
## Black 2 / White 2 sink a character 7 pixels into deep sand (`field_actor_tool.c`,
## `ActorTerrainEffect_DeepSand`: a draw offset of -7), leave a mark behind it on sand, snow and deep
## sand that stays 16 frames and fades out in 16 more (`fldeff_footmark.c`, `FootmarkTask_Update`,
## at the field's 30 frames a second) and start a big ripple at each step in a swamp
## (`ActorTerrainEffect_SplashOrSwamp`, `fldeff_ripple.c`: 4 frames of 3). La Base de Sky's bush depth
## (`Sprite_Character`, `pbBushDepthBitmap`) hides the bottom rows of a character with two softer rows
## over the cut; `sink_edge` does the same.

## The behavior's name (`TBehavior`), as painted on the map's Behavior layer.
@export var behavior: String = ""

@export_group("Sinking")
## Rows of the character's frame, counted from its bottom, that are not drawn while it stands here.
## Between two cells it changes row by row as the character walks.
@export_range(0, 32) var sink_depth: int = 0
## The character is also drawn that many pixels lower, so it sinks (Black 2 / White 2's deep sand)
## instead of only losing its feet (a bush in La Base de Sky).
@export var sink_lowers: bool = true
## Rows over the cut drawn half see-through, fading into the ground (0: a hard cut).
@export_range(0, 8) var sink_edge: int = 0

@export_group("Walking")
## How fast characters walk and run here, from 1 (as fast as anywhere) down. A step that starts or
## ends here takes the slower of its two cells. Jumps are not slowed.
@export_range(0.1, 1.0, 0.05) var speed_factor: float = 1.0

@export_group("Footprints")
## Whether a mark is left on each cell of this ground a character walks off.
@export var footprints: bool = false
## The mark: 16x16 frames, one row each for walking down, up, left and right when
## `footprint_directions` is on, else one picture drawn for walking down and turned. Empty: a small
## pair of prints in `footprint_color` is made.
@export var footprint_sheet: Texture2D
## The sheet has a row per direction (down, up, left, right).
@export var footprint_directions: bool = true
## The size of one mark in the sheet.
@export var footprint_frame_size: Vector2i = Vector2i(16, 16)
## A tint over the sheet; without a sheet, the colour of the made prints.
@export var footprint_color: Color = Color.WHITE
## Seconds a mark stays as it is.
@export_range(0.0, 10.0, 0.01) var footprint_seconds: float = 0.53
## Seconds it then takes to fade out.
@export_range(0.0, 10.0, 0.01) var footprint_fade: float = 0.53

@export_group("Splash")
## The splash or ripple at each step onto this ground: frames in a row. Empty: none.
@export var splash_sheet: Texture2D
@export var splash_frame_size: Vector2i = Vector2i(16, 16)
@export_range(1, 32) var splash_frames: int = 4
## Seconds per frame.
@export_range(0.01, 1.0, 0.01) var splash_seconds: float = 0.1
## Drawn in front of the character (over its feet) instead of under it.
@export var splash_front: bool = false
## Pixels the splash is moved from the bottom centre of the cell (down: round the sunk feet, as Black 2
## / White 2 set its big ripple lower and further back, `FldeffRipple_Start`).
@export var splash_offset: Vector2i = Vector2i.ZERO
## Waits until the character has walked onto the cell (on: a ring round its feet), else starts as the
## step starts, on the cell ahead.
@export var splash_on_arrival: bool = true

const MADE_PRINT_SIZE: int = 16

var _footprint_effect: TStepEffects.Effect = null
var _splash_effect: TStepEffects.Effect = null


## The footprint as a step effect (one frame, held `footprint_seconds`, fading `footprint_fade`), or
## null when this ground leaves none.
func footprint_effect() -> TStepEffects.Effect:
	if not footprints:
		return null
	if _footprint_effect != null:
		return _footprint_effect
	var effect: TStepEffects.Effect = TStepEffects.Effect.new()
	effect.behavior = behavior
	effect.frames = 1
	effect.seconds = maxf(0.01, footprint_seconds)
	effect.linger = footprint_fade
	effect.front = false
	effect.color = footprint_color
	if footprint_sheet != null:
		effect.texture = footprint_sheet
		effect.frame_size = footprint_frame_size
		effect.directions = footprint_directions
		effect.turn = not footprint_directions
	else:
		effect.texture = made_print(footprint_color)
		effect.frame_size = Vector2i(MADE_PRINT_SIZE, MADE_PRINT_SIZE)
		effect.color = Color.WHITE
		effect.turn = true
	_footprint_effect = effect
	return effect


## The splash as a step effect, or null when there is none.
func splash_effect() -> TStepEffects.Effect:
	if splash_sheet == null:
		return null
	if _splash_effect != null:
		return _splash_effect
	var effect: TStepEffects.Effect = TStepEffects.Effect.new()
	effect.behavior = behavior
	effect.texture = splash_sheet
	effect.frame_size = splash_frame_size
	effect.frames = maxi(1, splash_frames)
	effect.seconds = splash_seconds
	effect.front = splash_front
	effect.on_arrival = splash_on_arrival
	effect.shift = Vector2(splash_offset)
	_splash_effect = effect
	return effect


## Two small prints of `color`, one above the other, drawn for walking down: the default footprint.
static func made_print(color: Color) -> ImageTexture:
	var image: Image = Image.create(MADE_PRINT_SIZE, MADE_PRINT_SIZE, false, Image.FORMAT_RGBA8)
	var marks: Array[Rect2i] = [Rect2i(5, 2, 2, 4), Rect2i(9, 9, 2, 4)]
	for rect: Rect2i in marks:
		image.fill_rect(rect, color)
	return ImageTexture.create_from_image(image)
