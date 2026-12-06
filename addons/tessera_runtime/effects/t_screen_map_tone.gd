class_name TScreenMapTone
extends Resource
## How one kind of ground changes the screen effects on the maps that have it
## (`TMapProperties.tone`, `TesseraScreenEffects.map_tones`): a tint over the hour's and the
## weather's, and multipliers of the colour and the glow, on top of the weather's mood. For art the
## default effects do not suit: a map that is nearly all snow is over the glow's threshold
## everywhere, and the glow washes it out to white.

## The tone this belongs to.
@export var tone: TMapProperties.Tone = TMapProperties.Tone.NONE
## Multiplies the hour's tint (white leaves it).
@export var tint: Color = Color.WHITE
## Multiplies the strength of the cloud shadows.
@export_range(0.0, 3.0) var clouds: float = 1.0
## Multiply the effects' saturation, contrast and brightness.
@export_range(0.0, 2.0) var saturation: float = 1.0
@export_range(0.0, 2.0) var contrast: float = 1.0
@export_range(0.0, 2.0) var brightness: float = 1.0
## Multiplies the glow of the bright parts.
@export_range(0.0, 4.0) var bloom: float = 1.0
