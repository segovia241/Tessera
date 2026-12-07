"""Builds the soft ground's step art (deep snow, mud, deep sand) from pokebw2's field effect textures.

python3 tools/pokebw2/import_soft_ground_art.py [path to pokebw2]

pokebw2 draws the marks characters leave as billboards (`fldeff_footmark.c`, `FOOTMARK_TEXTURE_FILES`)
and the ripple of a swamp step with `fldeff_ripple.c` (`FldeffRipple_Start`, its big ripple, texture
46, 4 frames of 3 ticks: `RIPPLE_ANIM_SPREAD`). The textures are already PNGs in
res/field/effects/field_effect/<file>/. Each sheet written here has 16x16 frames:

- snow_footprints.png: snow footprints (`FOOTMARK_KIND_SNOW`, files 29-32: nf_mark_u/d/l/r), one
  frame per row, rows down, up, left, right (`TStepEffects` `directions`).
- deep_sand_tracks.png: deep sand tracks (`FOOTMARK_KIND_DEEP_SAND_TRACKS`, files 33-34: nc_mark_u for
  down and up, nc_mark_l for left and right; the turning pieces 35-38 are not used), rows as above.
- mud_ripple.png: the big ripple (file 46: ripple.1-4), 4 frames in a row.

Writes them to addons/tessera_runtime/field/soft_ground/.
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_runtime/field/soft_ground"
FRAME = 16
SNOW_ROWS = ["030/nf_mark_d.png", "029/nf_mark_u.png", "031/nf_mark_l.png", "032/nf_mark_r.png"]
DEEP_SAND_ROWS = ["033/nc_mark_u.png", "033/nc_mark_u.png", "034/nc_mark_l.png", "034/nc_mark_l.png"]
RIPPLE_FRAMES = ["046/ripple.1.png", "046/ripple.2.png", "046/ripple.3.png", "046/ripple.4.png"]


def sheet(source: Path, files: list, column: bool) -> Image.Image:
    size = (FRAME, FRAME * len(files)) if column else (FRAME * len(files), FRAME)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    for i, name in enumerate(files):
        picture = Image.open(source / name).convert("RGBA")
        if picture.size != (FRAME, FRAME):
            raise SystemExit("%s is %dx%d, not %dx%d" % (name, picture.width, picture.height, FRAME, FRAME))
        clean = Image.new("RGBA", picture.size, (0, 0, 0, 0))
        clean.putdata([p if p[3] > 0 else (0, 0, 0, 0) for p in picture.get_flattened_data()])
        out.paste(clean, (0, FRAME * i) if column else (FRAME * i, 0))
    return out


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    source = pokebw2 / "res/field/effects/field_effect"
    OUT.mkdir(parents=True, exist_ok=True)
    for name, files, column in [
        ("snow_footprints.png", SNOW_ROWS, True),
        ("deep_sand_tracks.png", DEEP_SAND_ROWS, True),
        ("mud_ripple.png", RIPPLE_FRAMES, False),
    ]:
        picture = sheet(source, files, column)
        picture.save(OUT / name)
        print("wrote %s (%dx%d)" % ((OUT / name).relative_to(ROOT), picture.width, picture.height))


if __name__ == "__main__":
    main()
