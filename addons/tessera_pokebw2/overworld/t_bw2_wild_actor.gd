class_name TBw2WildActor
extends TesseraActor
## A wild Pokémon out on the map (`TBw2WildOverworld`): the Pokémon it is, the encounter kind it came
## from and its state of movement (walking, swimming…), and when it came out.

var pokemon: TPokemon = null
var kind: StringName = &""
var state: TBw2OverworldArt.State = TBw2OverworldArt.State.WALK
var born_tick: int = 0
