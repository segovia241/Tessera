const LOCALID_MOM = 4
const LOCALID_TRUCK = 5

mapscripts LittlerootTown_MapScripts {
    MAP_SCRIPT_ON_FRAME_TABLE [
        VAR_LITTLEROOT_INTRO_STATE, 1 {
            lockall
            delay(15)
            applymovement(OBJ_EVENT_ID_PLAYER, moves(face_right, jump_right, delay_16, delay_16, delay_16))
            waitmovement(0)
            addobject(LOCALID_MOM)
            applymovement(LOCALID_MOM, moves(walk_down))
            waitmovement(0)
            delay(10)
            applymovement(LOCALID_MOM, moves(walk_down, walk_in_place_faster_left))
            waitmovement(0)
            msgbox("OPENING_MOM_OUR_NEW_HOME")
            closemessage
            applymovement(LOCALID_MOM, moves(delay_16, delay_8, walk_up))
            applymovement(OBJ_EVENT_ID_PLAYER, moves(delay_16, delay_8, walk_right, walk_in_place_faster_up))
            waitmovement(0)
            applymovement(LOCALID_MOM, moves(walk_up, set_invisible))
            applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_up))
            waitmovement(0)
            removeobject(LOCALID_MOM)
            removeobject(LOCALID_TRUCK)
            setvar(VAR_LITTLEROOT_INTRO_STATE, 3)
            warpsilent(MAP_LITTLEROOT_TOWN_BRENDANS_HOUSE_1F, 8, 7)
            releaseall
        }
    ]
}
