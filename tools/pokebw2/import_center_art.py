"""Copies the Pokémon Center healing art from pokeemerald (index 0 transparent):
python3 tools/pokebw2/import_center_art.py [pokeemerald]
addons/tessera_pokebw2/art/center/pokeball_glow.png (8x8, the ball on the machine) and
monitor.png (the two 24x16 frames of the monitor side by side).
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def rgba(path: Path) -> Image.Image:
    image = Image.open(path)
    out = image.convert("RGBA")
    out.putdata([(0, 0, 0, 0) if i == 0 else c for i, c in zip(image.get_flattened_data(), out.get_flattened_data())])
    return out


def main() -> None:
    emerald = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokeemerald"
    pics = emerald / "graphics/field_effects/pics"
    out = ROOT / "addons/tessera_pokebw2/art/center"
    out.mkdir(parents=True, exist_ok=True)
    rgba(pics / "pokeball_glow.png").save(out / "pokeball_glow.png")
    frames = [rgba(pics / "pokecenter_monitor" / ("%d.png" % i)) for i in range(2)]
    sheet = Image.new("RGBA", (48, 16), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        sheet.alpha_composite(frame, (i * 24, 0))
    sheet.save(out / "monitor.png")
    print("written", out)


if __name__ == "__main__":
    main()
