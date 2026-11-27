mapscripts OldaleTown_MapScripts {
    MAP_SCRIPT_ON_TRANSITION {
        if (flag(FLAG_RECEIVED_STARTER)) {
            setflag(FLAG_VISITED_OLDALE)
        }
    }
}
