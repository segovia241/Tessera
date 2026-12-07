// Pico Escarcha: Red waits on the summit's lookout (a PWT champion's sheet, Mega Charizard X,
// the PWT's battle music for him); its other people only talk (their texts are on the map), and its wild
// Pokémon come out on the open snow from the encounter table assets/encounters/trailer_snow.tres
// (the map's behaviour "encounter_floor", battle background "snow").
mapscripts TrailerSnow_MapScripts {
}

script TrailerSnow_Red {
    lock
    faceplayer
    cleartrainerflag(kuronia_red)
    battlecanlose
    trainerbattle_single(kuronia_red)
    special(HealPlayerParty)
    release
}
