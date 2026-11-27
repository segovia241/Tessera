const LOCALID_MOM = 1

mapscripts House1F_MapScripts {
    MAP_SCRIPT_ON_FRAME_TABLE [
        VAR_LITTLEROOT_INTRO_STATE, 3 {
            lockall
            applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_up, walk_up, face_left))
            waitmovement(0)
            msgbox("OPENING_MOM_NICE_IN_HERE")
            msgbox("OPENING_MOM_GO_SEE_ROOM")
            closemessage
            setvar(VAR_LITTLEROOT_INTRO_STATE, 4)
            releaseall
        }
        VAR_LITTLEROOT_INTRO_STATE, 5 {
            lockall
            applymovement(LOCALID_MOM, moves(face_up))
            waitmovement(0)
            msgbox("OPENING_MOM_COME_QUICKLY")
            closemessage
            msgbox("OPENING_MOM_TV")
            msgbox("OPENING_MOM_MISSED_HIM")
            msgbox("OPENING_MOM_GO_TO_LAB")
            closemessage
            setvar(VAR_LITTLEROOT_INTRO_STATE, 6)
            releaseall
        }
    ]
}

script House1F_GoSeeRoom {
    lockall
    applymovement(OBJ_EVENT_ID_PLAYER, moves(face_left))
    msgbox("OPENING_MOM_NOT_YET")
    closemessage
    applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_up))
    waitmovement(0)
    releaseall
}

script House1F_Mom {
    lock
    faceplayer
    if (var(VAR_LITTLEROOT_INTRO_STATE) < 5) {
        msgbox("OPENING_MOM_NOT_YET")
    } else {
        msgbox("OPENING_MOM_SEE_YOU")
    }
    release
}
