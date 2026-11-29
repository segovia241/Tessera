"""Turns animated sprites of the nextsprites folder (GIFs named as Pokémon Showdown's gen5ani sets:
gen5ani, gen5ani-back, gen5ani-shiny, gen5ani-back-shiny) into species sheets:

python3 tools/pokebw2/import_nextsprites.py <animated folder> <name>... [--from <nextsprites>]
    e.g. ... templates/pokebw2/assets/bw2/pokemon/animated rayquaza-mega lucario-mega

For each name (the GIF's, "rayquaza-mega") it writes into <animated folder>/<showdown id>/ the
sides the set has: front.png + front.json, front_shiny.png, back.png + back.json, back_shiny.png.
A side the set lacks is left as it is. A sheet is a grid of equal cells, one per different frame;
the json is the timeline `TSpeciesSheet` reads: [frame, ticks] at 60 ticks a second, looping.
"""
import json
import math
import re
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SIDES = {"front": "gen5ani", "front_shiny": "gen5ani-shiny", "back": "gen5ani-back", "back_shiny": "gen5ani-back-shiny"}
FPS = 60


def frames_of(path: Path):
    image = Image.open(path)
    frames = []
    for index in range(image.n_frames):
        image.seek(index)
        frames.append((image.convert("RGBA"), int(image.info.get("duration", 100)) or 100))
    return frames


def write_sheet(frames, png: Path, timeline: Path | None) -> None:
    cells = []
    order = []
    for frame, duration in frames:
        data = frame.tobytes()
        if data not in cells:
            cells.append(data)
        order.append([cells.index(data), max(1, round(duration * FPS / 1000))])
    width, height = frames[0][0].size
    columns = math.ceil(math.sqrt(len(cells)))
    rows = math.ceil(len(cells) / columns)
    sheet = Image.new("RGBA", (columns * width, rows * height), (0, 0, 0, 0))
    for index, data in enumerate(cells):
        sheet.paste(Image.frombytes("RGBA", (width, height), data), ((index % columns) * width, (index // columns) * height))
    png.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(png)
    if timeline is not None:
        timeline.write_text(json.dumps({"fps": FPS, "frame_size": [width, height], "columns": columns, "frame_count": len(cells),
                                        "sequences": [{"loop": True, "loop_start": 0, "frames": order}]}, separators=(",", ":")) + "\n")


def main() -> None:
    args = sys.argv[1:]
    source = ROOT.parent / "nextsprites"
    if "--from" in args:
        at = args.index("--from")
        source = Path(args[at + 1])
        del args[at:at + 2]
    target = Path(args[0])
    for name in args[1:]:
        folder = target / re.sub(r"[^a-z0-9]", "", name.lower())
        done = []
        for side, set_name in SIDES.items():
            gif = source / set_name / (name + ".gif")
            if not gif.exists():
                continue
            frames = frames_of(gif)
            base = side.split("_")[0]
            plain = source / SIDES[base] / (name + ".gif")
            if side != base and plain.exists() and len(frames_of(plain)) != len(frames):
                print("  %s: %s has other frames than %s, skipped" % (name, side, base))
                continue
            write_sheet(frames, folder / (side + ".png"), folder / (base + ".json") if side == base else None)
            done.append(side)
        print(name, "->", folder.name, done if done else "nothing found")


if __name__ == "__main__":
    main()
