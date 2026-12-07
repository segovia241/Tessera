// Riscos Ocres: Primal Groudon, a wild battle started at the place (its data, with the Orb held and its
// moves, in data/wild/kuronia_primal_groudon.json); it reverts as it comes out. Played again every time: the event hides
// once it is beaten or caught, until the map is entered again; the party is healed after.
mapscripts TrailerCrags_MapScripts {
}

script TrailerCrags_Groudon {
    lock
    msgbox("KURONIA_EVENT_GROUDON")
    battlecanlose
    setwildbattle(kuronia_primal_groudon)
    dowildbattle
    special(HealPlayerParty)
    release
}
