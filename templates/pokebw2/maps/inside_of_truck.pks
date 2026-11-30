mapscripts InsideOfTruck_MapScripts {
    MAP_SCRIPT_ON_LOAD {
        setmetatile(4, 1, METATILE_InsideOfTruck_ExitLight_Top, FALSE)
        setmetatile(4, 2, METATILE_InsideOfTruck_ExitLight_Mid, FALSE)
        setmetatile(4, 3, METATILE_InsideOfTruck_ExitLight_Bottom, FALSE)
    }
    MAP_SCRIPT_ON_FRAME_TABLE [
        VAR_LITTLEROOT_INTRO_STATE, 0 {
            lockall
            setflag(FLAG_HIDE_LITTLEROOT_TOWN_MOM_OUTSIDE)
            setrespawn(MAP_LITTLEROOT_TOWN_BRENDANS_HOUSE_2F)
            executetrucksequence
            setvar(VAR_LITTLEROOT_INTRO_STATE, 1)
            releaseall
        }
    ]
}

script InsideOfTruck_WoodsGuide {
    lock
    faceplayer
    msgbox("WOODS_GUIDE_ASK", MSGBOX_YESNO)
    if (var(VAR_RESULT) == NO) {
        msgbox("WOODS_GUIDE_LATER")
        release
        end
    }
    if (!flag(FLAG_WOODS_TEST_TEAM)) {
        givemon(SPECIES_SNIVY, 10)
        givemon(SPECIES_TEPIG, 10)
        givemon(SPECIES_OSHAWOTT, 10)
        giveitem(ITEM_POKE_BALL, 10)
        giveitem(ITEM_POTION, 5)
        setflag(FLAG_WOODS_TEST_TEAM)
        msgbox("WOODS_GUIDE_TEAM")
    }
    release
    warp(MAP_PETALBURG_WOODS, TestArrival)
}
