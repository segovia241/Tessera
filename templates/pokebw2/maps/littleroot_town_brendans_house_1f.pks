const LOCALID_MOM = 1

mapscripts House1F_MapScripts {
    MAP_SCRIPT_ON_FRAME_TABLE [
        VAR_LITTLEROOT_INTRO_STATE, 3 {
            lockall
            msgbox("OPENING_MOM_NICE_IN_HERE")
            applymovement(LOCALID_MOM, moves(face_left))
            applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_in_place_faster_right))
            waitmovement(0)
            msgbox("OPENING_MOM_GO_SEE_ROOM")
            closemessage
            setvar(VAR_LITTLEROOT_INTRO_STATE, 4)
            applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_up))
            applymovement(LOCALID_MOM, moves(walk_in_place_faster_up))
            waitmovement(0)
            releaseall
        }
        VAR_LITTLEROOT_INTRO_STATE, 5 {
            lockall
            setobjectxy(LOCALID_MOM, 4, 5)
            applymovement(LOCALID_MOM, moves(face_up))
            waitmovement(0)
            emote(LOCALID_MOM, EMOTE_EXCLAMATION)
            applymovement(LOCALID_MOM, moves(face_right))
            waitmovement(0)
            msgbox("OPENING_MOM_COME_QUICKLY")
            closemessage
            applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_down, walk_down, walk_left, walk_left, walk_left))
            waitmovement(0)
            msgbox("OPENING_MOM_TV")
            closemessage
            applymovement(LOCALID_MOM, moves(walk_left, walk_in_place_faster_right))
            waitmovement(0)
            applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_left, walk_in_place_faster_up))
            waitmovement(0)
            delay(30)
            applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_in_place_faster_left))
            waitmovement(0)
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
    applymovement(OBJ_EVENT_ID_PLAYER, moves(face_right))
    applymovement(LOCALID_MOM, moves(face_left))
    waitmovement(0)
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
