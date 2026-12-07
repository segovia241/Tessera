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

// A trainer in the plaza gives a Charizard (Charizardite X) and a Rayquaza, each with its moveset,
// once, when the party has room for both.
script TrailerTown_Gifts {
    lock
    faceplayer
    if (flag(FLAG_KURONIA_GOT_GIFTS)) {
        msgbox("KURONIA_NPC_GIFTS_AFTER")
    } else {
        getpartysize
        if (var(VAR_RESULT) > 4) {
            msgbox("KURONIA_NPC_GIFTS_FULL")
        } else {
            msgbox("KURONIA_NPC_GIFTS_GIVE")
            copyvar(VAR_0x8004, VAR_RESULT)
            givemon(SPECIES_CHARIZARD, 60, ITEM_CHARIZARDITE_X)
            teachmove(VAR_0x8004, MOVE_FLARE_BLITZ, 0)
            teachmove(VAR_0x8004, MOVE_DRAGON_CLAW, 1)
            teachmove(VAR_0x8004, MOVE_THUNDER_PUNCH, 2)
            teachmove(VAR_0x8004, MOVE_ROOST, 3)
            addvar(VAR_0x8004, 1)
            givemon(SPECIES_RAYQUAZA, 70)
            teachmove(VAR_0x8004, MOVE_DRAGON_ASCENT, 0)
            teachmove(VAR_0x8004, MOVE_EXTREME_SPEED, 1)
            teachmove(VAR_0x8004, MOVE_EARTHQUAKE, 2)
            teachmove(VAR_0x8004, MOVE_DRAGON_DANCE, 3)
            setflag(FLAG_KURONIA_GOT_GIFTS)
            playfanfare(ME_POKEGET)
            waitfanfare
            msgbox("KURONIA_NPC_GIFTS_DONE")
        }
    }
    release
    end
}
