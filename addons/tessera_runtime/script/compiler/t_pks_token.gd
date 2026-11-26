class_name TPksToken
extends RefCounted
## Token types of the .pks language (port of poryscript/token/token.go). A token is a Dictionary
## {type, literal, line, end_line}; parsers copy it with duplicate() before changing it. The type
## texts are the ones Poryscript uses, because they show up in error messages.

const ILLEGAL: String = "ILLEGAL"
const EOF: String = "EOF"

const IDENT: String = "IDENT"
const INT: String = "INT"
const STRING: String = "STRING"
const AUTOSTRING: String = "AUTOSTRING"
const RAWSTRING: String = "RAWSTRING"
const STRINGTYPE: String = "STRINGTYPE"

const ASSIGN: String = "="
const EQ: String = "=="
const NEQ: String = "!="
const LT: String = "<"
const GT: String = ">"
const LTE: String = "<="
const GTE: String = ">="
const AND: String = "&&"
const OR: String = "||"
const NOT: String = "!"
const MUL: String = "*"

const COMMA: String = ","
const COLON: String = ":"
const LPAREN: String = "("
const RPAREN: String = ")"
const LBRACE: String = "{"
const RBRACE: String = "}"
const LBRACKET: String = "["
const RBRACKET: String = "]"

const SCRIPT: String = "SCRIPT"
const RAW: String = "RAW"
const TEXT: String = "TEXT"
const MOVEMENT: String = "MOVEMENT"
const MART: String = "MART"
const MAPSCRIPTS: String = "MAPSCRIPTS"
const FORMAT: String = "FORMAT"
const VAR: String = "VAR"
const FLAG: String = "FLAG"
const DEFEATED: String = "DEFEATED"
const TRUE: String = "TRUE"
const FALSE: String = "FALSE"
const IF: String = "IF"
const ELSE: String = "ELSE"
const ELSEIF: String = "ELSEIF"
const DO: String = "DO"
const WHILE: String = "WHILE"
const BREAK: String = "BREAK"
const CONTINUE: String = "CONTINUE"
const SWITCH: String = "SWITCH"
const CASE: String = "CASE"
const DEFAULT: String = "DEFAULT"
const GLOBAL: String = "GLOBAL"
const LOCAL: String = "LOCAL"
const PORYSWITCH: String = "PORYSWITCH"
const CONST: String = "CONST"
const VALUE: String = "VALUE"
const MOVES: String = "MOVES"

const KEYWORDS: Dictionary = {
	"script": SCRIPT, "raw": RAW, "text": TEXT, "movement": MOVEMENT, "mart": MART,
	"mapscripts": MAPSCRIPTS, "format": FORMAT, "var": VAR, "flag": FLAG, "defeated": DEFEATED,
	"TRUE": TRUE, "FALSE": FALSE, "true": TRUE, "false": FALSE, "if": IF, "else": ELSE,
	"elif": ELSEIF, "do": DO, "while": WHILE, "break": BREAK, "continue": CONTINUE,
	"switch": SWITCH, "case": CASE, "default": DEFAULT, "global": GLOBAL, "local": LOCAL,
	"poryswitch": PORYSWITCH, "const": CONST, "value": VALUE, "moves": MOVES,
}


static func ident_type(ident: String) -> String:
	return KEYWORDS.get(ident, IDENT)


static func is_string_like(type: String) -> bool:
	return type == STRING or type == AUTOSTRING


static func make(type: String, literal: String, line: int, end_line: int = -1) -> Dictionary:
	return {"type": type, "literal": literal, "line": line, "end_line": line if end_line < 0 else end_line}
