const LOCALID_AIDE = 1

script Lab_Aide {
    lock
    faceplayer
    if (!flag(FLAG_RECEIVED_STARTER)) {
        msgbox("OPENING_AIDE_CHOOSE")
    } elif (!flag(FLAG_VISITED_OLDALE)) {
        msgbox("OPENING_AIDE_GO_OLDALE")
    } elif (!flag(FLAG_ADVENTURE_STARTED)) {
        msgbox("OPENING_AIDE_GIVE_BALLS")
        playfanfare(ME_ITEM)
        giveitem(ITEM_POKE_BALL, 5)
        waitfanfare
        setflag(FLAG_ADVENTURE_STARTED)
        msgbox("OPENING_AIDE_BALLS_ON_SALE")
    } else {
        msgbox("OPENING_AIDE_GOOD_LUCK")
    }
    release
}

script Lab_BallSnivy {
    setvar(VAR_0x8004, 0)
    goto(Lab_ChooseStarter)
}

script Lab_BallTepig {
    setvar(VAR_0x8004, 1)
    goto(Lab_ChooseStarter)
}

script Lab_BallOshawott {
    setvar(VAR_0x8004, 2)
    goto(Lab_ChooseStarter)
}

script Lab_ChooseStarter {
    lock
    if (flag(FLAG_RECEIVED_STARTER)) {
        msgbox("OPENING_BALL_EMPTY_ONES")
        release
        end
    }
    switch (var(VAR_0x8004)) {
        case 0:
            msgbox("OPENING_BALL_SNIVY", MSGBOX_YESNO)
        case 1:
            msgbox("OPENING_BALL_TEPIG", MSGBOX_YESNO)
        case 2:
            msgbox("OPENING_BALL_OSHAWOTT", MSGBOX_YESNO)
    }
    if (var(VAR_RESULT) == NO) {
        release
        end
    }
    switch (var(VAR_0x8004)) {
        case 0:
            givemon(SPECIES_SNIVY, 5)
            removeobject(2)
        case 1:
            givemon(SPECIES_TEPIG, 5)
            removeobject(3)
        case 2:
            givemon(SPECIES_OSHAWOTT, 5)
            removeobject(4)
    }
    playfanfare(ME_POKEGET)
    msgbox("OPENING_GOT_STARTER")
    waitfanfare
    setflag(FLAG_RECEIVED_STARTER)
    msgbox("OPENING_AIDE_AFTER_STARTER")
    release
}
