"""Builds the example folder of the species graphics bulk import from Tessera's own art: one form
per accepted kind of file, named as the import expects (see TSpeciesBulk).

  0025 Pikachu/           front.gif, front_shiny.gif, front_female.gif (GIFs from the animated
                          sheets), back@WxH@T.png and back_shiny@WxH@T.png (sprite sheets with the
                          frame size and ticks in the name), icon.png, icon_shiny.png,
                          overworld.png, overworld_shiny.png, footprint.png, cry.wav (a tone)
  0006 Charizard-Mega-X/  front.png (one still frame)

    python3 -I tools/pokebw2/make_bulk_example.py
"""
import json
import math
import os
import struct
import wave

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ANIMATED = os.path.join(ROOT, "templates/pokebw2/assets/bw2/pokemon/animated")
ICONS = os.path.join(ROOT, "templates/pokebw2/assets/bw2/pokemon/icons")
OVERWORLD = os.path.join(ROOT, "addons/tessera_pokebw2/art/pokemon/overworld")
FOOTPRINTS = os.path.join(ROOT, "templates/pokebw2/assets/bw2/pokemon/footprints")
OUT = os.path.join(ROOT, "app/modules/pokebw2/species_graphics/example")


def cells(sheet_path, meta):
    sheet = Image.open(sheet_path).convert("RGBA")
    w, h = meta["frame_size"]
    columns = meta["columns"]
    return [sheet.crop(((i % columns) * w, (i // columns) * h, (i % columns) * w + w, (i // columns) * h + h))
            for i in range(meta["frame_count"])]


def gif(species, side, variant, out_name, folder):
    meta = json.load(open(os.path.join(ANIMATED, species, side + ".json")))
    frames = cells(os.path.join(ANIMATED, species, side + variant + ".png"), meta)
    timeline = meta["sequences"][0]["frames"]
    shown = [frames[f] for f, _ in timeline]
    durations = [max(20, round(t * 1000 / 60 / 10) * 10) for _, t in timeline]
    paletted = exact_palette(shown)
    paletted[0].save(os.path.join(folder, out_name), save_all=True, append_images=paletted[1:], duration=durations,
                     loop=0, disposal=2, transparency=0, optimize=False)


def exact_palette(frames):
    """Paletted copies with every colour kept exactly (sprites have few colours) and index 0 clear,
    so the GIF has no dithering."""
    colors = []
    for frame in frames:
        for r, g, b, a in frame.getdata():
            if a >= 128 and (r, g, b) not in colors:
                colors.append((r, g, b))
    if len(colors) > 255:
        raise SystemExit("more than 255 colours")
    index = {c: i + 1 for i, c in enumerate(colors)}
    palette = [255, 0, 255] + [v for c in colors for v in c]
    palette += [0] * (768 - len(palette))
    out = []
    for frame in frames:
        p = Image.new("P", frame.size, 0)
        p.putpalette(palette)
        p.putdata([index[(r, g, b)] if a >= 128 else 0 for r, g, b, a in frame.getdata()])
        p.info["transparency"] = 0
        out.append(p)
    return out


def sheet(species, side, variant, folder, ticks):
    meta = json.load(open(os.path.join(ANIMATED, species, side + ".json")))
    frames = cells(os.path.join(ANIMATED, species, side + variant + ".png"), meta)
    w, h = meta["frame_size"]
    count = min(len(frames), 12)
    strip = Image.new("RGBA", (w * count, h), (0, 0, 0, 0))
    for i in range(count):
        strip.paste(frames[i], (i * w, 0))
    strip.save(os.path.join(folder, "%s%s@%dx%d@%d.png" % (side, variant, w, h, ticks)))


def tone(path):
    out = wave.open(path, "wb")
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(22050)
    samples = []
    for i in range(int(22050 * 0.35)):
        pitch = 880 + 440 * math.sin(i / 1800.0)
        fade = min(1.0, (int(22050 * 0.35) - i) / 2000.0)
        samples.append(struct.pack("<h", int(7000 * fade * math.sin(2 * math.pi * pitch * i / 22050))))
    out.writeframes(b"".join(samples))
    out.close()


def main():
    pikachu = os.path.join(OUT, "0025 Pikachu")
    mega = os.path.join(OUT, "0006 Charizard-Mega-X")
    for folder in (pikachu, mega):
        os.makedirs(folder, exist_ok=True)
        for name in os.listdir(folder):
            os.remove(os.path.join(folder, name))
    open(os.path.join(OUT, ".gdignore"), "w").close()
    gif("pikachu", "front", "", "front.gif", pikachu)
    gif("pikachu", "front", "_shiny", "front_shiny.gif", pikachu)
    gif("pikachu", "front", "_female", "front_female.gif", pikachu)
    sheet("pikachu", "back", "", pikachu, 6)
    sheet("pikachu", "back", "_shiny", pikachu, 6)
    Image.open(os.path.join(ICONS, "pikachu.png")).save(os.path.join(pikachu, "icon.png"))
    shiny_icon = os.path.join(ICONS, "pikachu_shiny.png")
    if os.path.isfile(shiny_icon):
        Image.open(shiny_icon).save(os.path.join(pikachu, "icon_shiny.png"))
    Image.open(os.path.join(OVERWORLD, "pikachu", "normal.png")).save(os.path.join(pikachu, "overworld.png"))
    Image.open(os.path.join(OVERWORLD, "pikachu", "shiny.png")).save(os.path.join(pikachu, "overworld_shiny.png"))
    Image.open(os.path.join(FOOTPRINTS, "pikachu.png")).save(os.path.join(pikachu, "footprint.png"))
    tone(os.path.join(pikachu, "cry.wav"))
    first = Image.open(os.path.join(ANIMATED, "charizardmegax", "front.png")).convert("RGBA").crop((0, 0, 160, 160))
    first.crop(first.getbbox()).save(os.path.join(mega, "front.png"))
    for folder in (pikachu, mega):
        print(os.path.basename(folder), sorted(os.listdir(folder)))


main()
