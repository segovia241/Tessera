class_name TKuroniaEntryTint
extends Node
## Gives each entry of an in-game menu its own colour: the node `tinted_node` of every row is
## modulated by the colour of the row's entry id. Put it inside the menu screen.

## The menu whose rows are tinted. Empty: the parent.
@export var menu: TStartMenuScreen
## The node inside a row that takes the colour.
@export var tinted_node: NodePath = ^"Accent"
@export var colors: Dictionary[StringName, Color] = {}
## The colour of an entry that `colors` does not list.
@export var fallback: Color = Color(0.133, 0.655, 0.992, 1.0)


func _ready() -> void:
	var target: TStartMenuScreen = menu if menu != null else get_parent() as TStartMenuScreen
	if target == null or target.rows == null:
		return
	target.rows.child_entered_tree.connect(_on_row_added)
	for row: Node in target.rows.get_children():
		tint(row)


func tint(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var row: TStartMenuEntryRow = node as TStartMenuEntryRow
	if row == null:
		return
	var accent: CanvasItem = row.get_node_or_null(tinted_node) as CanvasItem
	if accent == null:
		return
	accent.modulate = colors.get(row.entry.id, fallback) as Color if row.entry != null else fallback


func _on_row_added(node: Node) -> void:
	tint.call_deferred(node)
