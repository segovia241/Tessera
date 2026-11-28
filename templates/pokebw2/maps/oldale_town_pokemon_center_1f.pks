script PokemonCenter_Nurse {
    lock
    faceplayer
    msgbox("CENTER_NURSE_WELCOME", MSGBOX_YESNO)
    if (var(VAR_RESULT) == NO) {
        msgbox("CENTER_NURSE_BYE")
        release
        end
    }
    msgbox("CENTER_NURSE_TAKE")
    closemessage
    applymovement(1, moves(face_left))
    waitmovement(0)
    dofieldeffect(FLDEFF_POKECENTER_HEAL)
    waitfieldeffect(FLDEFF_POKECENTER_HEAL)
    applymovement(1, moves(face_down))
    waitmovement(0)
    special(HealPlayerParty)
    msgbox("CENTER_NURSE_DONE")
    msgbox("CENTER_NURSE_BYE")
    release
}

script PokemonCenter_PC {
    lockall
    msgbox("CENTER_PC_BOOT")
    msgbox("CENTER_PC_OPENED")
    special(ShowPokemonStorageSystemPC)
    releaseall
}
