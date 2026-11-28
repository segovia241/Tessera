class_name PSDexItems
extends PSObject
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

var dex: Variant = null
var itemCache: Variant = null
var allCache: Variant = null
const _CTOR_FIELDS_PSDexItems: Dictionary = {"allCache": true, "dex": true, "itemCache": true}

func _init(dex: Variant = null) -> void:
	if PSObject._skip_init:
		return
	self.itemCache = JSMap.new()
	self.allCache = JS.NULL
	self.dex = dex

func get_(name_: Variant = null) -> Variant:
	if ((name_) and ((not (JS.type_of(name_) == "string")))):
		return name_
	var id: Variant = (PSDexDataMod.toID(name_.strip_edges()) if name_ else "")
	return self.getByID(id)

func getByID(id: Variant = null) -> Variant:
	if ((JS.seq(id, "")) or (JS.seq(id, "constructor"))):
		return PSDexItemsMod.EMPTY_ITEM
	var item: Variant = self.itemCache.get_(id)
	if item:
		return item
	if JS.truthy(self.dex.getAlias(id)):
		item = self.get_(self.dex.getAlias(id))
		if JS.getp(item, "exists"):
			self.itemCache.set_(id, item)
		return item
	if ((((JS.truthy(id)) and (not (JS.truthy(JS.getp(JS.getp(self.dex.data, "Items"), id)))))) and (JS.truthy(JS.getp(JS.getp(self.dex.data, "Items"), (JS.string(id) + "berry"))))):
		item = self.getByID((JS.string(id) + "berry"))
		self.itemCache.set_(id, item)
		return item
	if ((JS.truthy(id)) and (JS.call_method(JS.getp(self.dex.data, "Items"), "hasOwnProperty", [id]))):
		var itemData: Variant = JS.getp(JS.getp(self.dex.data, "Items"), id)
		item = PSItem.new(JS.merge([{"name": id}, itemData]))
		if (JS.to_num(JS.getp(item, "gen")) > JS.to_num(self.dex.gen)):
			JS.setp((item), "isNonstandard", "Future")
		if self.dex.parentMod:
			var parent: Variant = self.dex.mod(self.dex.parentMod)
			if JS.seq(itemData, JS.getp(JS.getp(parent.data, "Items"), id)):
				var parentItem: Variant = parent.items.getByID(id)
				if JS.seq(JS.getp(item, "isNonstandard"), JS.getp(parentItem, "isNonstandard")):
					item = parentItem
	else:
		item = PSItem.new({"name": id, "exists": false})
	if JS.getp(item, "exists"):
		self.itemCache.set_(id, JS.call_fn(self.dex.deepFreeze, self.dex, [item]))
	return item

func all() -> Variant:
	if JS.truthy(self.allCache):
		return self.allCache
	var items: Variant = []
	for _k1: Variant in JS.keys(JS.getp(self.dex.data, "Items")):
		var id: Variant = _k1
		items.append(self.getByID(id))
	self.allCache = items
	return self.allCache
