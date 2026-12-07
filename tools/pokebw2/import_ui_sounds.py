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
    "tb_start": "a side's party ball gauge starts to slide in at a trainer battle's start (btlv_b_gauge.c)",
    "tb_kon": "a ball of the gauge stops in its place",
    "tb_kara": "an empty place of the gauge stops in its place",
    "toujou_small": "a Pokémon a trainer sent out lands, under 50 kg (effect 008)",
    "toujou_mid": "the same, from 50 kg",
    "toujou_large": "the same, from 150 kg",
    "message": "the level-up stats window shows its next page or closes (plist_item.c, btlv_scu.c)",
    "nigeru": "a battle is fled: \"Got away safely!\", a wild Pokémon fleeing (btl_server_flow.c, SC_MSG_STD_SE 0x48 and 0x4b)",
    "fld_02": "a tree cut down by Cut goes away (global_10000 Script_5, after ActorDelete)",
    "fld_03": "a Strength boulder is pushed (EventStrengthRockPush_Callback)",
    "fld_04": "a pushed boulder drops into a hole; also the rock Rock Smash breaks (B2W2 has no Rock Smash on the map)",
    "fld_81": "the climb up a waterfall starts (FieldPlayerGrid_JumpUpStart)",
    "fld_82": "a swimmer starts down a waterfall (FieldPlayerGrid_UpdateJumpDown)",
    "fld_83": "the climb up a waterfall lands on the water above (FieldPlayerGrid_JumpUpLand)",
    "mscl_07": "the C-Gear's own buttons: power, help, customize (c_gear_sw.c, CGearSw_CheckTouch, CGearSw_CreateTouchEvent)",
    "decide3": "a C-Gear marker is touched and its connection starts (c_gear_sw.c, CGearSw_CreateTouchEvent)",
    "sys_100": "a C-Gear marker that cannot be used now (c_gear_sw.c, CGearSw_CreateTouchEvent, CGearSw_StateRefused)",
    "sys_69": "a button of the C-Gear's connection menu (ircbattlemenu.c, IrcMenu_MainTouch)",
    "sys_70": "the connection menu's back button (ircbattlemenu.c, IrcMenu_MainTouch, IRC_MENU_MAIN_BACK)",
    "fld_124": "two games are linked and the friend is registered (ircbattlematch.c, IrcBattleMatch_StateShowFriendResult)",
}
## Sounds taken from the game running in DeSmuME instead of rendered: NoomEngine's renderer has no
## PSG noise channel, which SEQ_SE_TB_START plays on. It was recorded in Route 20's trainer battle
## with every channel but 15 muted (`CommonSettings.spu_muteChannels`), from the frame it takes the
## channel to the end of its second note (0.56 s), and raised 11 dB, as much as the renderer raises
## SEQ_SE_TB_KARA over the same recording, so the two keep the game's balance. It is kept in the
## repository; this script never writes it.
## SEQ_SE_NIGERU (PLAYER_SE_PSG, program 126) is on the same noise channel. It was recorded fleeing the
## capture test's wild battle (`states_cmd.dst`, Run touched at frame 140) with every channel but 15
## muted: it takes the channel from the music's drums as "Got away safely!" is written (frame 230.5)
## and is cut at frame 298, before the drums take it back, with a 10 ms fade; raised 11 dB as
## SEQ_SE_TB_START. Kept in the repository as well.
RECORDED = {"tb_start", "nigeru"}
JINGLES = {
    "lvup": "a Pokémon grows a level in battle (btl_client.c, SEQ_ME_LVUP)",
    "pokeget": "a wild Pokémon is caught (btl_client.c, BALL_THROW_SEQ_MSG: SEQ_ME_POKEGET, 0x518)",
}


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    noom = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT.parent / "NoomEngine"
    sys.path.insert(0, str(noom / "tools/rpg"))
    from nds_sseq import render
    out_dir = ROOT / "addons/tessera_pokebw2/audio/se"
    out_dir.mkdir(parents=True, exist_ok=True)
    for name in SOUNDS:
        if name in RECORDED or (out_dir / (name + ".ogg")).exists():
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
