class_name TBw2ChallengeMode
extends Resource
## One way to play a new game, chosen first on the New Game rules screen (`TBw2ChallengeScreen.modes`):
## Normal, Nuzlocke, Randomlocke. Choosing it sets its switches (`flags_on`, `flags_off`: the modes'
## own flags, such as `FLAG_NUZLOCKE`), which the rules screen then leaves out of its rows, and shows
## the tabs of `sections` (flag sections) so the player sets the rest of the mode's rules.

@export var id: StringName = &""
## The mode's name and what it means: translation keys.
@export var title_key: String = ""
@export var description_key: String = ""
## The flag sections whose rules are shown after choosing it, one tab each, in order. Empty: the
## mode has nothing to set and the game can begin at once.
@export var sections: PackedStringArray = []
## Switches turned on and off when the mode is chosen.
@export var flags_on: PackedStringArray = []
@export var flags_off: PackedStringArray = []
## Switches turned on when the mode is chosen that stay rules the player can change (the Nuzlocke
## modes turn the level caps on, which Normal turns off).
@export var shown_flags_on: PackedStringArray = []


## Sets the mode's switches.
func apply() -> void:
	for flag_name: String in flags_on:
		TGameFlags.set_value(StringName(flag_name), true, TGameFlags.Kind.SWITCH)
	for flag_name: String in flags_off:
		TGameFlags.set_value(StringName(flag_name), false, TGameFlags.Kind.SWITCH)
	for flag_name: String in shown_flags_on:
		TGameFlags.set_value(StringName(flag_name), true, TGameFlags.Kind.SWITCH)


## Whether the mode sets `flag_name` itself (the rules screen does not show it).
func sets(flag_name: String) -> bool:
	return flags_on.has(flag_name) or flags_off.has(flag_name)
