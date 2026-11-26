const LOCALID_GUARD = 2
const LOCALID_BALL = 3

mapscripts Town_MapScripts {
    MAP_SCRIPT_ON_TRANSITION {
        setvar(VAR_TEMP_1, 7)
        setflag(FLAG_TEMP_VISITED)
        msgbox("Never shown: map scripts on load do not wait.")
    }
    MAP_SCRIPT_ON_FRAME_TABLE [
        VAR_TOWN_INTRO, 0 {
            lockall
            msgbox("Welcome to the town!")
            setvar(VAR_TOWN_INTRO, 1)
            releaseall
        }
    ]
}

script Town_Guard {
    lock
    faceplayer
    if (flag(FLAG_TOWN_HELPED)) {
        msgbox("Thanks again, {PLAYER}.")
    } else {
        msgbox("Will you help me?", MSGBOX_YESNO)
        if (var(VAR_RESULT) == YES) {
            setflag(FLAG_TOWN_HELPED)
            addvar(VAR_TOWN_HELPS, 1)
            msgbox("Thank you!")
            closemessage
            applymovement(LOCALID_GUARD, moves(walk_right, face_left))
            waitmovement(LOCALID_GUARD)
        } else {
            msgbox("Oh. Maybe later.")
        }
    }
    release
    end
}

script Town_Ball {
    lock
    msgbox("Found a ball.")
    removeobject(LOCALID_BALL)
    release
    end
}

script Town_Trigger {
    lockall
    applymovement(OBJ_EVENT_ID_PLAYER, moves(walk_down))
    waitmovement(0)
    setflag(FLAG_TOWN_TRIGGERED)
    releaseall
    end
}
