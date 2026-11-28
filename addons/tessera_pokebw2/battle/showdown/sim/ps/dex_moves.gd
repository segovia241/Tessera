class_name PSDexMoves
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var dex: Variant = null
var moveCache: Variant = null
var allCache: Variant = null
const _CTOR_FIELDS_PSDexMoves: Dictionary = {"allCache": true, "dex": true, "moveCache": true}

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.moveCache = JSMap.new()
	self.allCache = JS.NULL
	self.dex = dex

func get_(name_: Variant = null) -> Variant:
	if ((JS.truthy(name_)) and ((not (JS.type_of(name_) == "string")))):
		return name_
	var id: Variant = (PSDexDataMod.toID(name_.strip_edges()) if name_ else "")
	return self.getByID(id)

func getByID(id: Variant = null) -> Variant:
	if ((JS.seq(id, "")) or (JS.seq(id, "constructor"))):
		return PSDexMovesMod.EMPTY_MOVE
	var move: Variant = self.moveCache.get_(id)
	if JS.truthy(move):
		return move
	if JS.truthy(self.dex.getAlias(id)):
		move = self.get_(self.dex.getAlias(id))
		if JS.getp(move, "exists"):
			self.moveCache.set_(id, move)
		return move
	if JS.call_method(id, "startsWith", ["hiddenpower"]):
		id = JS.getp(JS.regex("([a-z]*)([0-9]*)", "").exec(id), 1)
	if ((JS.truthy(id)) and (JS.call_method(JS.getp(self.dex.data, "Moves"), "hasOwnProperty", [id]))):
		var moveData: Variant = JS.getp(JS.getp(self.dex.data, "Moves"), id)
		move = PSDataMove.new(JS.merge([{"name": id}, moveData]))
		if (JS.to_num(JS.getp(move, "gen")) > JS.to_num(self.dex.gen)):
			JS.setp((move), "isNonstandard", "Future")
		if self.dex.parentMod:
			var parentMod: Variant = self.dex.mod(self.dex.parentMod)
			if JS.seq(moveData, JS.getp(JS.getp(parentMod.data, "Moves"), id)):
				var parentMove: Variant = parentMod.moves.getByID(id)
				if JS.seq(JS.getp(move, "isNonstandard"), JS.getp(parentMove, "isNonstandard")):
					move = parentMove
	else:
		move = PSDataMove.new({"name": id, "exists": false})
	if JS.getp(move, "exists"):
		self.moveCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [move]))
	return move

func all() -> Variant:
	if JS.truthy(self.allCache):
		return self.allCache
	var moves: Variant = []
	for _k1: Variant in JS.keys(JS.getp(self.dex.data, "Moves")):
		var id: Variant = _k1
		moves.append(self.getByID(id))
	self.allCache = moves
	return self.allCache
