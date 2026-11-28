const LOCALID_BREEDER = 1
const LOCALID_COMPANION = 3

mapscripts TestMap_MapScripts {
    MAP_SCRIPT_ON_TRANSITION {
        if (!flag(FLAG_TESTMAP_READY)) {
            clearflag(FLAG_CAN_SURF)
            setflag(FLAG_TESTMAP_READY)
        }
    }
}

script TestMap_SignWelcome {
    msgbox("TESTMAP_SIGN_WELCOME", MSGBOX_SIGN)
    end
}

script TestMap_SignDebug {
    msgbox("TESTMAP_SIGN_DEBUG", MSGBOX_SIGN)
    end
}

script TestMap_SignMultiplayer {
    msgbox("TESTMAP_SIGN_MULTIPLAYER", MSGBOX_SIGN)
    end
}

script TestMap_SignFollowers {
    msgbox("TESTMAP_SIGN_FOLLOWERS", MSGBOX_SIGN)
    end
}

script TestMap_SignScreens {
    msgbox("TESTMAP_SIGN_SCREENS", MSGBOX_SIGN)
    end
}

script TestMap_SignNames {
    msgbox("TESTMAP_SIGN_NAMES", MSGBOX_SIGN)
    end
}

script TestMap_SignItems {
    msgbox("TESTMAP_SIGN_ITEMS", MSGBOX_SIGN)
    end
}

script TestMap_SignSurf {
    msgbox("TESTMAP_SIGN_SURF", MSGBOX_SIGN)
    end
}

script TestMap_SignLedge {
    msgbox("TESTMAP_SIGN_LEDGE", MSGBOX_SIGN)
    end
}

script TestMap_SignGrass {
    msgbox("TESTMAP_SIGN_GRASS", MSGBOX_SIGN)
    end
}

script TestMap_SignData {
    msgbox("TESTMAP_SIGN_DATA", MSGBOX_SIGN)
    end
}

script TestMap_Reset {
    lock
    faceplayer
    msgbox("TESTMAP_RESET_ASK", MSGBOX_YESNO)
    if (var(VAR_RESULT) == YES) {
        clearflag(FLAG_CAN_SURF)
        clearflag(FLAG_BADGE01_GET)
        clearflag(FLAG_TESTMAP_GOT_MONS)
        clearflag(FLAG_TESTMAP_BALL_POTION)
        clearflag(FLAG_TESTMAP_BALL_POKE_BALL)
        clearflag(FLAG_TESTMAP_BALL_BERRY)
        resetseason
        msgbox("TESTMAP_RESET_DONE")
    }
    release
    end
}

script TestMap_Breeder {
    lock
    faceplayer
    special(HealPlayerParty)
    if (flag(FLAG_TESTMAP_GOT_MONS)) {
        msgbox("TESTMAP_BREEDER_AFTER")
    } else {
        getpartysize
        if (var(VAR_RESULT) > 3) {
            msgbox("TESTMAP_BREEDER_FULL")
        } else {
            copyvar(VAR_0x8004, VAR_RESULT)
            givemon(SPECIES_OSHAWOTT, 20)
            teachmove(VAR_0x8004, MOVE_SURF, 3)
            givemon(SPECIES_PIKACHU, 20)
            givemon(SPECIES_TEPIG, 20)
            setflag(FLAG_TESTMAP_GOT_MONS)
            msgbox("TESTMAP_BREEDER_GIVE")
        }
    }
    release
    end
}

script TestMap_Leader {
    lock
    faceplayer
    if (flag(FLAG_CAN_SURF)) {
        msgbox("TESTMAP_LEADER_AGAIN", MSGBOX_YESNO)
        if (var(VAR_RESULT) == YES) {
            clearflag(FLAG_CAN_SURF)
            clearflag(FLAG_BADGE01_GET)
            msgbox("TESTMAP_LEADER_TAKEN")
        }
    } else {
        msgbox("TESTMAP_LEADER_GIVE")
        setflag(FLAG_BADGE01_GET)
        setflag(FLAG_CAN_SURF)
        msgbox("TESTMAP_LEADER_GOT")
    }
    release
    end
}

script TestMap_Companion {
    lock
    faceplayer
    if (flag(FLAG_TESTMAP_PAIRED)) {
        msgbox("TESTMAP_COMPANION_FOLLOWING")
        release
        end
    }
    msgbox("TESTMAP_COMPANION_ASK", MSGBOX_YESNO)
    if (var(VAR_RESULT) == YES) {
        msgbox("TESTMAP_COMPANION_COME")
        closemessage
        release
        actorpairset(LOCALID_COMPANION, TRUE)
        setflag(FLAG_TESTMAP_PAIRED)
        end
    }
    msgbox("TESTMAP_COMPANION_LATER")
    release
    end
}

script TestMap_Rest {
    lock
    faceplayer
    if (flag(FLAG_TESTMAP_PAIRED)) {
        msgbox("TESTMAP_REST_END")
        closemessage
        release
        actorpairend(DIR_SOUTH)
        clearflag(FLAG_TESTMAP_PAIRED)
        end
    }
    msgbox("TESTMAP_REST_INFO")
    release
    end
}

script TestMap_NeedParty {
    msgbox("TESTMAP_NEED_PARTY")
    release
    end
}

script TestMap_ScreenParty {
    lock
    faceplayer
    getpartysize
    if (var(VAR_RESULT) == 0) {
        goto(TestMap_NeedParty)
    }
    msgbox("TESTMAP_SCREEN_PARTY")
    openscreen("party")
    release
    end
}

script TestMap_ScreenSummary {
    lock
    faceplayer
    getpartysize
    if (var(VAR_RESULT) == 0) {
        goto(TestMap_NeedParty)
    }
    msgbox("TESTMAP_SCREEN_SUMMARY")
    openscreen("summary")
    release
    end
}

script TestMap_ScreenBag {
    lock
    faceplayer
    msgbox("TESTMAP_SCREEN_BAG")
    openscreen("bag")
    release
    end
}

script TestMap_ScreenOptions {
    lock
    faceplayer
    msgbox("TESTMAP_SCREEN_OPTIONS")
    openscreen("options")
    release
    end
}

script TestMap_ScreenSave {
    lock
    faceplayer
    msgbox("TESTMAP_SCREEN_SAVE")
    openscreen("save")
    release
    end
}

script TestMap_ScreenTitleMenu {
    lock
    faceplayer
    msgbox("TESTMAP_SCREEN_TITLE_MENU", MSGBOX_YESNO)
    if (var(VAR_RESULT) == YES) {
        openscreen("title_menu")
    }
    release
    end
}

script TestMap_ScreenGender {
    lock
    faceplayer
    msgbox("TESTMAP_SCREEN_GENDER")
    openscreen("gender_select")
    release
    end
}

script TestMap_NamePlayer {
    lock
    faceplayer
    msgbox("TESTMAP_NAME_PLAYER")
    nameplayer
    msgbox("TESTMAP_NAME_PLAYER_DONE")
    release
    end
}

script TestMap_NameNickname {
    lock
    faceplayer
    getpartysize
    if (var(VAR_RESULT) == 0) {
        goto(TestMap_NeedParty)
    }
    msgbox("TESTMAP_NAME_NICKNAME")
    setvar(VAR_0x8004, 0)
    special(ChangePokemonNickname)
    msgbox("TESTMAP_NAME_NICKNAME_DONE")
    release
    end
}

script TestMap_NameBox {
    lock
    faceplayer
    if (!flag(FLAG_TESTMAP_BOX_NAMED)) {
        setstringvar(TEXT_TESTMAP_BOX, "TESTMAP_BOX_DEFAULT")
        setflag(FLAG_TESTMAP_BOX_NAMED)
    }
    msgbox("TESTMAP_NAME_BOX")
    namebox(TEXT_TESTMAP_BOX)
    msgbox("TESTMAP_NAME_BOX_DONE")
    release
    end
}

script TestMap_Messages {
    lock
    faceplayer
    msgbox("TESTMAP_MESSAGES_ASK", MSGBOX_YESNO)
    if (var(VAR_RESULT) == YES) {
        msgbox("TESTMAP_MESSAGES_YES")
    } else {
        msgbox("TESTMAP_MESSAGES_NO")
    }
    message("TESTMAP_MESSAGES_PICK")
    waitmessage
    multichoice(0, 0, "TESTMAP_MESSAGES_COLORS", FALSE)
    switch (var(VAR_RESULT)) {
        case 0:
            setstringvar(TEXT_TESTMAP_COLOR, "TESTMAP_COLOR_RED")
        case 1:
            setstringvar(TEXT_TESTMAP_COLOR, "TESTMAP_COLOR_GREEN")
        case 2:
            setstringvar(TEXT_TESTMAP_COLOR, "TESTMAP_COLOR_BLUE")
        default:
            setstringvar(TEXT_TESTMAP_COLOR, "TESTMAP_COLOR_NONE")
    }
    msgbox("TESTMAP_MESSAGES_TEXT_VAR")
    release
    end
}

script TestMap_PlaceName {
    lock
    faceplayer
    msgbox("TESTMAP_PLACE_NAME")
    closemessage
    placename
    release
    end
}

script TestMap_Season {
    lock
    faceplayer
    message("TESTMAP_SEASON_ASK")
    waitmessage
    multichoice(0, 0, "TESTMAP_SEASON_CHOICES", FALSE)
    switch (var(VAR_RESULT)) {
        case 0:
            seasonbanner
        case 1:
            getseason(VAR_0x8005)
            if (var(VAR_0x8005) == 0) {
                setseason(SEASON_WINTER)
            } else {
                subvar(VAR_0x8005, 1)
                setseason(VAR_0x8005)
            }
            msgbox("TESTMAP_SEASON_BACK")
        case 2:
            resetseason
            msgbox("TESTMAP_SEASON_CLOCK")
    }
    release
    end
}

script TestMap_Gifts {
    lock
    faceplayer
    msgbox("TESTMAP_GIFTS_HELLO")
    giveitem(ITEM_TM01)
    giveitem(ITEM_BICYCLE)
    giveitem(ITEM_SUPER_POTION, 2)
    msgbox("TESTMAP_GIFTS_BYE")
    release
    end
}

script TestMap_BallPotion {
    finditem(ITEM_POTION)
    end
}

script TestMap_BallPokeBall {
    finditem(ITEM_POKE_BALL, 3)
    end
}

script TestMap_BallBerry {
    finditem(ITEM_ORAN_BERRY, 2)
    end
}
