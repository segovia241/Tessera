"""Imports trainers from pokebw2 for the field and the battle, with NoomEngine's extractor
(tools/extract/bw2_trainers.py: each sprite's MCSS puppet baked into frames and a timeline) and its
sequence player (tools/rpg/nds_sseq.py):

python3 tools/pokebw2/import_trainers.py [sprite ...] [--pokebw2 PATH] [--noom PATH]   (needs ffmpeg)
(a sprite is a front sprite, or `back/<sprite>` for the player's back sprites)

Writes:
- addons/tessera_pokebw2/battle/trainers/classes.json: every trainer class of tr_tool.c by its id
  ("youngster"): name, sex, front and back sprite, eye music (SEQ_BGM_EYE_*), battle music, victory
  music and base money.
- addons/tessera_pokebw2/battle/trainers/front/<sprite>/frames.png and anim.json for the sprites
  named (by default `SPRITES`): the frames and, at 60 frames a second, sequence 0 (the trainer
  appearing, effect 0x237's McssPlayAnim) and 1 (standing, in a loop); back/<sprite>/ the same for
  the player's back sprites (`back/pkmn_trainer_nate`), whose sequence 1 is the throw (0x234).
- addons/tessera_pokebw2/field/music/<track>.ogg: the eye, battle and victory music of the classes
  that use those sprites, intro and one turn of the loop; music loops from where its loop starts.
- addons/tessera_pokebw2/art/emotes/bw2_<kind>.png: the field's emotion bubbles (fldeff_emotion_bubble.c,
  field_effect models 050 to 053): exclamation, question, note, ellipsis.
A file already there is left as it is (delete it to make it again).
"""
import argparse
import json
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TRAINERS = ROOT / "addons/tessera_pokebw2/battle/trainers"
MUSIC = ROOT / "addons/tessera_pokebw2/field/music"
EMOTES = ROOT / "addons/tessera_pokebw2/art/emotes"
SPRITES = ["youngster", "lass"]
BUBBLES = {"050": "exclamation", "051": "question", "052": "note", "053": "ellipsis"}
IMPORT = """[remap]

importer="oggvorbisstr"
type="AudioStreamOggVorbis"

[params]

loop={loop}
loop_offset={offset}
bpm=0
beat_count=0
bar_beats=4
"""


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("sprites", nargs="*", default=SPRITES)
    parser.add_argument("--pokebw2", default=str(ROOT.parent / "pokebw2"))
    parser.add_argument("--noom", default=str(ROOT.parent / "NoomEngine"))
    args = parser.parse_args()
    pokebw2 = Path(args.pokebw2)
    noom = Path(args.noom)
    sys.path.insert(0, str(noom / "tools/extract"))
    sys.path.insert(0, str(noom / "tools/rpg"))
    import bw2_trainers
    from nds_sseq import render

    read_nitro = bw2_trainers._nitro_reader(str(pokebw2))
    classes = bw2_trainers.read_classes(str(pokebw2))
    TRAINERS.mkdir(parents=True, exist_ok=True)
    (TRAINERS / "classes.json").write_text(json.dumps(classes, indent=1, ensure_ascii=False, sort_keys=True) + "\n", encoding="utf-8")
    for name in args.sprites:
        side, sprite = name.split("/", 1) if "/" in name else ("front", name)
        out = TRAINERS / side / sprite
        if (out / "anim.json").exists():
            continue
        info = bw2_trainers.write_sprite(str(pokebw2 / "res/trainers/sprites" / side / sprite), str(out), read_nitro)
        portrait = out / "portrait.png"
        if portrait.exists():
            portrait.unlink()
        print("%s/%s: %d frames, %d sequences" % (side, sprite, info["frame_count"], len(info["sequences"])))
    tracks = set()
    for data in classes.values():
        if data["front"] in args.sprites:
            tracks.update(track for track in (data["eye_music"], data["battle_music"], data["win_music"]) if track)
    MUSIC.mkdir(parents=True, exist_ok=True)
    for track in sorted(tracks):
        out = MUSIC / (track + ".ogg")
        if out.exists():
            continue
        try:
            loop = render(str(pokebw2 / "res/sound"), track, str(out))
        except SystemExit:
            loop = None
            render(str(pokebw2 / "res/sound"), track, str(out), one_shot=True)
        (MUSIC / (track + ".ogg.import")).write_text(IMPORT.format(loop="true" if loop is not None else "false", offset=round(loop or 0.0, 4)))
        print("music", track, "loop at", loop)
    EMOTES.mkdir(parents=True, exist_ok=True)
    for model, kind in BUBBLES.items():
        out = EMOTES / ("bw2_%s.png" % kind)
        if not out.exists():
            shutil.copyfile(pokebw2 / "res/field/effects/field_effect" / model / "sisen_ef.png", out)


if __name__ == "__main__":
    main()
