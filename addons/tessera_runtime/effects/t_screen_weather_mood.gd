class_name TScreenWeatherMood
extends Resource
## How one weather changes the screen effects outdoors (`TesseraScreenEffects.weather_moods`): a
## tint over the hour's, and multipliers of the cloud shadows, the colour and the glow. A weather
## with no mood leaves the effects as they are.

## The weather this mood belongs to.
@export var weather: TMapProperties.Weather = TMapProperties.Weather.NONE
## Multiplies the hour's tint (white leaves it).
@export var tint: Color = Color.WHITE
## Multiplies the strength of the cloud shadows (0: none, an even sky).
@export_range(0.0, 3.0) var clouds: float = 1.0
## Multiply the effects' saturation, contrast and brightness.
@export_range(0.0, 2.0) var saturation: float = 1.0
@export_range(0.0, 2.0) var contrast: float = 1.0
@export_range(0.0, 2.0) var brightness: float = 1.0
## Multiplies the glow of the bright parts.
@export_range(0.0, 4.0) var bloom: float = 1.0
## How much of the effects' sunlight this weather brings (harsh sun: 1).
@export_range(0.0, 1.0) var sun: float = 0.0
