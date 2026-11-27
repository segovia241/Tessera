mapscripts House2F_MapScripts {
    MAP_SCRIPT_ON_FRAME_TABLE [
        VAR_LITTLEROOT_INTRO_STATE, 4 {
            lockall
            msgbox("OPENING_OWN_ROOM")
            closemessage
            setflag(FLAG_VISITED_OWN_ROOM)
            setvar(VAR_LITTLEROOT_INTRO_STATE, 5)
            releaseall
        }
    ]
}
