@tool
class_name TBw2FieldEvent
extends Node
## What a character on a Pokémon map is, beyond talking: an item ball, a hidden item, a berry tree,
## a static Pokémon (a legendary waiting on the map), a trainer, or an obstacle a field move clears
## ([TBw2Obstacles]): a tree Cut cuts down, a rock Rock Smash breaks, a boulder Strength pushes (the
## character is made `pushable`; one without a sheet wears the game's, `TBw2Obstacles.default_sheet`).
## Add it as a child named
## `Pokemon` of a TesseraActor that has a TesseraEvent: when the map runs it builds the event's
## script (`TBw2FieldEvents.source`) and points the TesseraEvent at it, so the map editor sets only
## these fields. Item balls, hidden items and static Pokémon go away for good through the
## TesseraEvent's `event_flag`.

enum Kind { ITEM, HIDDEN_ITEM, BERRY_TREE, STATIC, TRAINER, CUT_TREE, ROCK_SMASH, STRENGTH_BOULDER }

@export var kind: Kind = Kind.ITEM
## Item id (items, hidden items, berries).
@export var item: String = ""
@export_range(1, 99) var quantity: int = 1
## Showdown species name of a static Pokémon.
@export var species: String = ""
@export_range(1, 100) var level: int = 50
## A trainer of the project (`TBw2Trainers.DIR/<id>.json`, made in the editor's Trainers module)
## whose name, class, team, money and texts this character battles with; empty: the fields below.
@export var trainer_id: String = ""
## A trainer's team: "Species level" per Pokémon.
@export var party: PackedStringArray = PackedStringArray()
## A trainer's name as the game shows it ("Youngster Joey"); empty: the character's node name.
@export var trainer_name: String = ""
## A trainer's Black 2 / White 2 class (`TBw2TrainerClasses`, "youngster", "lass"): the music
## that plays when it spots the player, its battle and victory music and its sprite in the battle.
@export var trainer_class: String = ""
## A trainer's class base money: the prize is 4 × its last Pokémon's level × this.
@export_range(0, 255) var money_base: int = 4
## A trainer that battles with two Pokémon at once (B2W2's `BTL_STYLE_DOUBLE`: twins, backers,
## hooligans), the first two of its team out together.
@export var double_battle: bool = false
## The other half of a double battle trainer (the twin standing with it, as B2W2 pairs two
## characters of one trainer, the second with script 5000 + its id): only one of them needs the
## team; when either sees the player both show "!" and walk up together, each says its intro and
## they battle as one trainer.
@export var pair: NodePath
## How many cells a trainer sees ahead.
@export_range(0, 10) var sight: int = 3
## What a trainer says before battling and after losing.
@export_multiline var intro_text: String = ""
@export_multiline var defeat_text: String = ""


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if kind == Kind.STRENGTH_BOULDER and get_parent() is TesseraActor:
		(get_parent() as TesseraActor).pushable = true
	if get_parent() is TesseraActor and (get_parent() as TesseraActor).sheet == null:
		var default_sheet: Texture2D = TBw2Obstacles.default_sheet(kind)
		if default_sheet != null:
			get_parent().set_deferred(&"sheet", default_sheet)
	var event: TesseraEvent = get_parent().get_node_or_null("Event") as TesseraEvent if get_parent() != null else null
	if event == null:
		return
	var path: String = TBw2FieldEvents.PROGRAM_PREFIX + str(get_path())
	TScript.register_program(path, TBw2FieldEvents.source(self))
	event.script_label = path + ":Main"
	if kind == Kind.TRAINER and sight > 0:
		TBw2Trainers.watch.call_deferred(self)
