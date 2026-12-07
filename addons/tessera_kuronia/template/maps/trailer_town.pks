// Pueblo Farol: the visiting trainers of the trailer. Each battles every time it is talked to (its
// trainer flag is cleared first), the battle can be lost without blacking out, and the party is healed
// after it, so a scene can be played again.
mapscripts TrailerTown_MapScripts {
}

script TrailerTown_Mega {
    lock
    faceplayer
    cleartrainerflag(kuronia_mega)
    battlecanlose
    trainerbattle_single(kuronia_mega)
    special(HealPlayerParty)
    release
}

script TrailerTown_ZMove {
    lock
    faceplayer
    cleartrainerflag(kuronia_zmove)
    battlecanlose
    trainerbattle_single(kuronia_zmove)
    special(HealPlayerParty)
    release
}

script TrailerTown_Tera {
    lock
    faceplayer
    cleartrainerflag(kuronia_tera)
    battlecanlose
    trainerbattle_single(kuronia_tera)
    special(HealPlayerParty)
    release
}

script TrailerTown_Dynamax {
    lock
    faceplayer
    cleartrainerflag(kuronia_dynamax)
    battlecanlose
    trainerbattle_single(kuronia_dynamax)
    special(HealPlayerParty)
    release
}

script TrailerTown_Gigantamax {
    lock
    faceplayer
    cleartrainerflag(kuronia_gigantamax)
    battlecanlose
    trainerbattle_single(kuronia_gigantamax)
    special(HealPlayerParty)
    release
}
