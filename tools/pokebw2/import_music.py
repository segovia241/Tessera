"""Renders B2W2's music for the Pokémon template from pokebw2's sound data with NoomEngine's
sequence player (tools/rpg/nds_sseq.py: the bank's instruments over the wave archives).

python3 tools/pokebw2/import_music.py [pokebw2] [NoomEngine] [--only name ...]

Music (`TRACKS`, intro then one turn of the loop) goes to templates/pokebw2/assets/audio/music/<name>.ogg
with an .import that loops from where the loop starts; jingles (`JINGLES`, played once) to
templates/pokebw2/assets/audio/me/<name>.ogg. Scripts name them MUS_<NAME> and ME_<NAME>
(`playbgm(MUS_POKECEN)`, `playfanfare(ME_ASA)`), and maps set them as their music. `--only` renders
just the tracks and jingles named.
"""
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TRACKS = {
    "starting2": "the professor's introduction",
    "t_01": "the home town",
    "t_02": "the next town",
    "r_a": "the first routes",
    "labo": "the professor's lab",
    "pokecen": "Pokémon Centers",
    "d_01": "forests (Pinwheel Forest's inner part, pinwheel_forest_2 zone)",
}
JINGLES = {
    "asa": "healing (Pokémon Center, bed)",
    "item": "an item obtained",
    "keyitem": "a key item obtained",
    "pokeget": "a Pokémon received",
}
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
    args = sys.argv[1:]
    only = set()
    if "--only" in args:
        only = set(args[args.index("--only") + 1:])
        args = args[:args.index("--only")]
    pokebw2 = Path(args[0]) if len(args) > 0 else ROOT.parent / "pokebw2"
    noom = Path(args[1]) if len(args) > 1 else ROOT.parent / "NoomEngine"
    sys.path.insert(0, str(noom / "tools/rpg"))
    from nds_sseq import render
    snd = str(pokebw2 / "res/sound")
    music = ROOT / "templates/pokebw2/assets/audio/music"
    jingles = ROOT / "templates/pokebw2/assets/audio/me"
    music.mkdir(parents=True, exist_ok=True)
    jingles.mkdir(parents=True, exist_ok=True)
    for name in TRACKS:
        if only and name not in only:
            continue
        out = music / (name + ".ogg")
        try:
            loop = render(snd, name, str(out))
        except SystemExit:
            loop = None
            render(snd, name, str(out), one_shot=True)
        (music / (name + ".ogg.import")).write_text(IMPORT.format(loop="true", offset=round(loop or 0.0, 4)))
        print(name, "loop at", loop)
    for name in JINGLES:
        if only and name not in only:
            continue
        out = jingles / (name + ".ogg")
        render(snd, name, str(out), group="me", one_shot=True)
        (jingles / (name + ".ogg.import")).write_text(IMPORT.format(loop="false", offset=0))
        print(name, "jingle")


if __name__ == "__main__":
    main()
