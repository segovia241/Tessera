// Scripts del Centro Pokémon (scenes/maps/pokecenter.tscn, script_file del mapa). Como los de
// B2W2: la enfermera es el script común global_2100 (Script_1), lo de después de perder es el 2001
// (global_2000 Script_2, EventBattleLose) y el PC abre las cajas.
// Otro Centro puede usar la misma enfermera con script_label
// "res://scripts/maps/pokecenter.pks:PokemonCenter_EventScript_Enfermera" y un nodo MaquinaCuracion
// (con seis Marker2D: los huecos de las Balls) donde esté la máquina.
// Guía del lenguaje: docs/SCRIPTING.md.

// La enfermera: ¿curar?, la máquina con las Balls y la fanfarria, curar y apuntar este sitio para
// volver si se pierde (setrespawn sin argumentos: la casilla delante de ella).
script PokemonCenter_EventScript_Enfermera {
    lock
    faceplayer
    msgbox("Hola, te damos la bienvenida al\nCentro Pokémon.\pAquí curamos a tus Pokémon\ny les devolvemos toda su energía.\p¿Quieres que descansen tus Pokémon?", MSGBOX_YESNO)
    if (var(VAR_RESULT) == YES) {
        message("De acuerdo, me quedo con\ntus Pokémon un momento.")
        waitmessage
        call(PokemonCenter_EventScript_Curar)
        setrespawn
        msgbox("Gracias por esperar.\pTus Pokémon ya están\nen plena forma.")
    }
    call(PokemonCenter_EventScript_Despedida)
    release
    end
}

// L_0625 / L_0144 de B2W2: se gira hacia la máquina, pone una Ball por Pokémon (PokecenPlay-
// HealingSequence; aquí FLDEFF_POKECENTER_HEAL), suena la fanfarria, cura y se vuelve.
script PokemonCenter_EventScript_Curar {
    applymovement(VAR_LAST_TALKED, moves(face_right))
    waitmovement(VAR_LAST_TALKED)
    dofieldeffect(FLDEFF_POKECENTER_HEAL)
    waitfieldeffect(FLDEFF_POKECENTER_HEAL)
    special(HealPlayerParty)
    applymovement(VAR_LAST_TALKED, moves(face_down))
    waitmovement(VAR_LAST_TALKED)
    return
}

// L_0578: la reverencia y «¡Esperamos volver a verte!».
script PokemonCenter_EventScript_Despedida {
    applymovement(VAR_LAST_TALKED, moves(face_down, delay_16))
    waitmovement(VAR_LAST_TALKED)
    msgbox("¡Esperamos volver a verte!")
    return
}

// Después de perder (lo lanza Blackout al llegar, con la enfermera en VAR_LAST_TALKED y el jugador
// delante de ella): «Primero vamos a curar a tus Pokémon», la máquina, y su consejo (sin medallas)
// o «¡Ya está!» (con alguna).
script PokemonCenter_EventScript_TrasPerder {
    lockall
    delay(16)
    message("Primero vamos a curar a tus Pokémon.")
    waitmessage
    call(PokemonCenter_EventScript_Curar)
    closemessage
    applymovement(VAR_LAST_TALKED, moves(face_down, delay_16))
    waitmovement(VAR_LAST_TALKED)
    specialvar(VAR_RESULT, GetBadgeCount)
    if (var(VAR_RESULT) == 0) {
        msgbox("Ven al Centro Pokémon cuando los PS\nde tus Pokémon estén bajos.\pY si vas a viajar lejos, compra\nPociones en la Tienda Pokémon.\p¡Buena suerte!")
    } else {
        msgbox("¡Ya está! Todos sanos y contentos.\p¡Buena suerte y cuídate!")
    }
    releaseall
    end
}

// El PC del Centro: se enciende y abre las cajas (StorageScreen).
script PokemonCenter_EventScript_PC {
    lockall
    playse(SE_PC_ON)
    msgbox("{PLAYER} ha encendido el PC.")
    playse(SE_PC_LOGIN)
    special(ShowPokemonStorageSystemPC)
    playse(SE_PC_LOGOFF)
    releaseall
    end
}
