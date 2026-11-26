class_name TBw2BattleScreen
extends TGameScreen
## The battle as a game screen (id `battle`): `battle_scene.tscn` in its own 640x360 viewport, so
## the battle's HUD layer stays under the screens opened over it (the bag, the party, messages),
## and `fade` over everything. Opened by itself it shows the battle scene's sample; a wild battle
## (`TBw2WildBattle`) opens it and drives it. The battle scene takes its own input, so the screen
## lets every game action through and Cancel does not close it.

@export var battle_scene: TBattleScene
@export var fade: ColorRect
@export var fade_time: float = 0.3
## The backdrop nodes tinted by environment: `environments` maps an environment id (`grass`,
## `water`, `cave`...) to the colours of `sky` and `ground`, in that order.
@export var sky: CanvasItem
@export var ground: CanvasItem
@export var environments: Dictionary[String, PackedColorArray] = {
	"grass": PackedColorArray([Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0)]),
	"dark_grass": PackedColorArray([Color(0.85, 0.95, 0.85), Color(0.7, 0.85, 0.65)]),
	"water": PackedColorArray([Color(0.85, 0.95, 1.1), Color(0.55, 0.75, 1.1)]),
	"cave": PackedColorArray([Color(0.55, 0.5, 0.5), Color(0.75, 0.62, 0.5)]),
}

var environment: String = ""


func _opened() -> void:
	set_environment(String(args.get("environment", "")))


func _action(_action_name: StringName) -> bool:
	return false


## Tints the backdrop for an environment id; unknown ids leave it as designed.
func set_environment(id: String) -> void:
	environment = id
	var colors: PackedColorArray = environments.get(id, PackedColorArray())
	if colors.size() > 0 and sky != null:
		sky.modulate = colors[0]
	if colors.size() > 1 and ground != null:
		ground.modulate = colors[1]


## Fades to `alpha` of black (1 covers the battle, 0 shows it). Instant with `seconds` 0.
func fade_to(alpha: float, seconds: float = -1.0) -> void:
	if fade == null:
		return
	var duration: float = fade_time if seconds < 0.0 else seconds
	if duration <= 0.0 or not is_inside_tree():
		fade.color.a = alpha
		return
	var tween: Tween = create_tween()
	tween.tween_property(fade, "color:a", alpha, duration)
	await tween.finished
