// Scripts del Pueblo Esmeralda (scenes/maps/emerald_town.tscn) y de su Centro Pokémon y su tienda
// (emerald_pokecenter.tscn, emerald_mart.tscn). El pueblo se genera con tools/emerald/build_emerald_town.py
// a partir de los tiles de pokeemerald; estos scripts se escriben a mano. Guía: docs/SCRIPTING.md.

// PNJ con msgbox
script EmeraldTown_EventScript_Vecina {
    lock
    faceplayer
    msgbox("¡Hola! Este pueblo está hecho con los tiles de Pokémon Esmeralda.
            El agua y las flores se mueven como en la GBA, y en el estanque
            de ahí abajo se puede hacer Surf.")
    release
    end
}

script EmeraldTown_EventScript_Pescador {
    lock
    faceplayer
    msgbox("En este estanque pican Pokémon de agua. Si tienes una caña,
            ¡prueba a pescar desde la orilla!")
    release
    end
}

// Entrenadora (trainer_type 1, trainer_range 4 en la escena). Si ya está vencida, sigue al momento.
script EmeraldTown_EventScript_Entrenadora {
    lock
    faceplayer
    trainerbattle_single(TRAINER_CHICA_ANA, "¡Te he visto pasar por la hierba alta! ¡A luchar!", "¡Jo! ¡Si íbamos ganando!")
    msgbox("Los salientes de aquí arriba se saltan hacia abajo. Por eso entrené en la hierba.")
    release
    end
}

// Objetos: en el suelo (Poké Ball) y oculto
script EmeraldTown_EventScript_SuperBall {
    lock
    finditem(ITEM_GREAT_BALL)
    release
    end
}

script EmeraldTown_EventScript_Oculto {
    lock
    finditem(ITEM_SUPER_POTION)
    release
    end
}

// Centro Pokémon: la enfermera cura al equipo.
script EmeraldTown_EventScript_Enfermera {
    lock
    faceplayer
    msgbox("¡Hola! Bienvenido al Centro Pokémon.
            Vamos a curar a tus Pokémon.")
    special(HealPlayerParty)
    msgbox("¡Listo! Tus Pokémon están en plena forma.
            ¡Esperamos volver a verte!")
    release
    end
}

// Tienda
mart EmeraldTown_Mart {
    ITEM_POKE_BALL
    ITEM_POTION
    ITEM_ANTIDOTE
    ITEM_PARALYZE_HEAL
    ITEM_ESCAPE_ROPE
    ITEM_REPEL
    ITEM_NONE
}

script EmeraldTown_EventScript_Dependiente {
    lock
    faceplayer
    msgbox("¡Bienvenido! ¿Qué te pongo?")
    pokemart(EmeraldTown_Mart)
    msgbox("¡Gracias por tu compra!")
    release
    end
}
