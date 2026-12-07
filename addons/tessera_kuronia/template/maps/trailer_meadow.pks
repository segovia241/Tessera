// Prado Susurro: the raid den. A Dynamax raid against Kyurem (data/wild/kuronia_raid_kyurem.json) every time it is touched; the den hides
// once the raid is won or Kyurem is caught, until the map is entered again; the party is healed after.
mapscripts TrailerMeadow_MapScripts {
}

script TrailerMeadow_RaidDen {
    lock
    msgbox("KURONIA_RAID_DEN")
    battlecanlose
    raidbattle(kuronia_raid_kyurem)
    special(HealPlayerParty)
    release
}
