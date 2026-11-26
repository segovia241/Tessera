class_name TPksAst
extends RefCounted
## Syntax tree of the .pks language (port of poryscript/ast/ast.go). Nodes are objects because
## the emitter keys dictionaries by loops and switches; tokens are Dictionaries (TPksToken.make).


class Text:
	var name: String = ""
	var value: String = ""
	var string_type: String = ""
	var is_global: bool = false
	var token: Dictionary = {}


class Program:
	var top_level_statements: Array = []
	var texts: Array = []


class Statement:
	var token: Dictionary = {}

	func all_children() -> Array:
		return []


class ScriptStatement extends Statement:
	var name: String = ""
	var body: BlockStatement
	var scope: String = TPksToken.GLOBAL


class BlockStatement extends Statement:
	var statements: Array = []


class CommandStatement extends Statement:
	var name: String = ""
	var args: Array = []


class LabelStatement extends Statement:
	var name: String = ""
	var is_global: bool = false


class RawStatement extends Statement:
	var value: String = ""


class TextStatement extends Statement:
	var name: String = ""
	var value: String = ""
	var string_type: String = ""
	var scope: String = TPksToken.GLOBAL


class MovementStatement extends Statement:
	var name: String = ""
	var movement_commands: Array = []
	var scope: String = TPksToken.LOCAL


class MartStatement extends Statement:
	var name: String = ""
	var token_items: Array = []
	var items: Array = []
	var scope: String = TPksToken.LOCAL


class BooleanExpression:
	pass


class BinaryExpression extends BooleanExpression:
	var left: BooleanExpression
	var operator: String = ""
	var right: BooleanExpression


const NORMAL_COMPARISON: int = 0
const STRICT_VALUE_COMPARISON: int = 1


class OperatorExpression extends BooleanExpression:
	var operand: Dictionary = {}
	var operator: String = ""
	var comparison_value: String = ""
	var comparison_value_type: int = 0
	var type: String = ""
	var preamble_statement: CommandStatement


class ConditionExpression:
	var expression: BooleanExpression
	var body: BlockStatement


class IfStatement extends Statement:
	var consequence: ConditionExpression
	var elif_consequences: Array = []
	var else_consequence: BlockStatement


class WhileStatement extends Statement:
	var consequence: ConditionExpression


class DoWhileStatement extends Statement:
	var consequence: ConditionExpression


class BreakStatement extends Statement:
	var scope_statement: Statement


class ContinueStatement extends Statement:
	var loop_statement: Statement


class SwitchCase:
	var value: Dictionary = {}
	var body: BlockStatement
	var is_default: bool = false


class SwitchStatement extends Statement:
	var operand: Dictionary = {}
	var cases: Array = []
	var default_case: SwitchCase


class MapScript:
	var type: Dictionary = {}
	var name: String = ""
	var script_stmt: ScriptStatement


class TableMapScriptEntry:
	var condition: Dictionary = {}
	var comparison: String = ""
	var name: String = ""
	var script_stmt: ScriptStatement


class TableMapScript:
	var type: Dictionary = {}
	var name: String = ""
	var entries: Array = []


class MapScriptsStatement extends Statement:
	var name: String = ""
	var map_scripts: Array = []
	var table_map_scripts: Array = []
	var scope: String = TPksToken.GLOBAL
