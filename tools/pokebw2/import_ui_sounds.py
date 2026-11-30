"""Renders B2W2's interface sound effects from pokebw2's sound data with NoomEngine's sequence player
(tools/rpg/nds_sseq.py), for the game's menus: python3 tools/pokebw2/import_ui_sounds.py [pokebw2] [NoomEngine]
-> addons/tessera_pokebw2/audio/se/<name>.ogg, trimmed of the silence after the last note. A sound
already there is left as it is (delete it to render it again).
Jingles (`JINGLES`, sequences of the group `me`) go to addons/tessera_pokebw2/audio/me/<name>.ogg.
The field menu (src/ov036/field_menu.c) plays SEQ_SE_OPEN1 when it opens, SEQ_SE_CLOSE1 when it
closes, SEQ_SE_SELECT1 when the cursor moves and SEQ_SE_DECIDE1 on a choice.
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOUNDS = {
    "open1": "a menu opens",
    "close1": "a menu closes",
    "select1": "the cursor moves",
    "decide1": "a choice is made",
    "cancel1": "back out of a choice",
    "save": "the game is saved",
    "dead": "a Pokémon faints (effect 010)",
    "nageru": "a Poké Ball is thrown (effect 009, the capture)",
    "bowa2": "the Ball opens: the Pokémon goes in, or breaks out",
    "sys_91": "the Ball closes on the Pokémon",
    "kon": "the Ball bounces on the ground",
    "bowa1": "the Ball shakes",
    "getting": "the Ball clicks shut: caught",
    "shooter": "an ability pop-up slides in (btlv_scu.c)",
    "decide6": "the ability pop-up flashes",
    "exp": "the experience bar fills (btlv_gauge.c)",
    "expmax": "the experience bar reaches the next level",
    "fld_07": "a trainer spots the player: the \"!\" bubble (fldeff_emotion_bubble.c)",
    "toujou_small": "a Pokémon a trainer sent out lands, under 50 kg (effect 008)",
    "toujou_mid": "the same, from 50 kg",
    "toujou_large": "the same, from 150 kg",
    "message": "the level-up stats window shows its next page or closes (plist_item.c, btlv_scu.c)",
}
JINGLES = {
    "lvup": "a Pokémon grows a level in battle (btl_client.c, SEQ_ME_LVUP)",
}


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    noom = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT.parent / "NoomEngine"
    sys.path.insert(0, str(noom / "tools/rpg"))
    from nds_sseq import render
    out_dir = ROOT / "addons/tessera_pokebw2/audio/se"
    out_dir.mkdir(parents=True, exist_ok=True)
    for name in SOUNDS:
        if (out_dir / (name + ".ogg")).exists():
            continue
        raw = out_dir / (name + ".raw.ogg")
        render(str(pokebw2 / "res/sound"), name, str(raw), group="se", one_shot=True)
        out = out_dir / (name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw), "-af",
                        "areverse,silenceremove=start_periods=1:start_threshold=-60dB,areverse", "-c:a", "libvorbis", "-q:a", "6", str(out)], check=True)
        raw.unlink()
        print(name, SOUNDS[name])
    jingle_dir = ROOT / "addons/tessera_pokebw2/audio/me"
    jingle_dir.mkdir(parents=True, exist_ok=True)
    for name in JINGLES:
        if (jingle_dir / (name + ".ogg")).exists():
            continue
        render(str(pokebw2 / "res/sound"), name, str(jingle_dir / (name + ".ogg")), group="me", one_shot=True)
        print(name, JINGLES[name])


if __name__ == "__main__":
    main()
