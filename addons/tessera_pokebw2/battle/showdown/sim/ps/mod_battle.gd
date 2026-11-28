class_name PSBattleMod
extends RefCounted
@warning_ignore_start("unused_parameter", "unused_variable", "unused_private_class_variable", "shadowed_variable", "shadowed_variable_base_class", "shadowed_global_identifier", "incompatible_ternary", "standalone_ternary")

static var __version: Variant = null
static var splitRegex: Variant = null

static func _static_init() -> void:
	splitRegex = JS.regex("^\\|split\\|p([1234])\\n(.*)\\n(.*)|.+", "gm")

static func extractChannelMessages(message: Variant = null, channelIds: Variant = null) -> Variant:
	var channelIdSet: Variant = JSSet.new(channelIds)
	var channelMessages: Variant = {JS.key(-1): [], "0": [], "1": [], "2": [], "3": [], "4": []}
	var _it1: Variant = JS.iter(JS.call_method(message, "matchAll", [PSBattleMod.splitRegex]))
	var _i2: Variant = 0
	while _i2 < _it1.size():
		var _t3: Variant = _it1[_i2]
		var lineMatch: Variant = JS.getp(_t3, 0)
		var playerMatch: Variant = JS.getp(_t3, 1)
		var secretMessage: Variant = JS.getp(_t3, 2)
		var sharedMessage: Variant = JS.getp(_t3, 3)
		_i2 += 1
		var player: Variant = (JS.parse_int(playerMatch) if playerMatch else 0)
		var _it4: Variant = JS.iter(channelIdSet)
		var _i5: Variant = 0
		while _i5 < _it4.size():
			var channelId: Variant = _it4[_i5]
			_i5 += 1
			var line: Variant = lineMatch
			if JS.truthy(player):
				line = (secretMessage if ((JS.seq(channelId, -1)) or (JS.seq(player, channelId))) else sharedMessage)
				if not (line):
					continue
			JS.call_method(JS.getp(channelMessages, channelId), "push", [line])
	return channelMessages
