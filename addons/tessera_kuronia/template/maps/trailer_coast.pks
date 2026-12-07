// Costa Brisa: Primal Kyogre, a wild battle started at the place (its data, with the Orb held and its
// moves, in data/wild/kuronia_primal_kyogre.json); it reverts as it comes out. Played again every time: the event hides
// once it is beaten or caught, until the map is entered again; the party is healed after.
mapscripts TrailerCoast_MapScripts {
}

script TrailerCoast_Kyogre {
    lock
    msgbox("KURONIA_EVENT_KYOGRE")
    battlecanlose
    setwildbattle(kuronia_primal_kyogre)
    dowildbattle
    special(HealPlayerParty)
    release
}
