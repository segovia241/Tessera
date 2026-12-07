"""Kuronia's Dynamax HP boxes: the battle's own plates, the same size, made red.

python3 addons/tessera_kuronia/tools/make_dynamax_hp_box.py

Reads the foe plate (Kuronia's `art/battle/hpbox_foe.png`) and the player plate (Black 2 / White 2's
`hpbox_player.png`, which Kuronia's battle keeps) and maps every colour to a red one. Nothing is
scaled or widened: the plates keep the normal boxes' size. Only a raid's foe box is longer: the red
foe plate with `RAID_EXTRA` more pixels of HP bar slot, made by repeating the slot's two-pixel
pattern (columns `RAID_FROM`, `RAID_FROM` + 1).
Writes `art/battle/hpbox_dynamax_foe.png`, `hpbox_dynamax_player.png` and `hpbox_raid_foe.png`.
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
KURONIA = ROOT / "addons/tessera_kuronia"

# Plate colour -> Dynamax colour. The greys of the mesh and outline become dark reds, the light
# greys of the bar's slot and the HP letters pink, the EXP letters' blues warm pinks.
RED = {
    (16, 16, 16): (42, 5, 12),
    (24, 24, 24): (86, 12, 26),
    (49, 49, 49): (132, 20, 40),
    (74, 82, 82): (60, 10, 20),
    (156, 148, 156): (238, 128, 146),
    (246, 246, 246): (255, 236, 240),
    (0, 123, 156): (200, 52, 84),
    (0, 189, 246): (255, 132, 156),
}

PLATES = [
    (KURONIA / "art/battle/hpbox_foe.png", KURONIA / "art/battle/hpbox_dynamax_foe.png"),
    (ROOT / "addons/tessera_pokebw2/battle/scene/art/bw2/hpbox_player.png", KURONIA / "art/battle/hpbox_dynamax_player.png"),
]


RAID_SOURCE = KURONIA / "art/battle/hpbox_dynamax_foe.png"
RAID_TARGET = KURONIA / "art/battle/hpbox_raid_foe.png"
RAID_FROM = 60
RAID_EXTRA = 48


def recolour(image: Image.Image) -> Image.Image:
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            if a == 0:
                continue
            if (r, g, b) not in RED:
                raise SystemExit("colour %s at %d,%d has no red" % ((r, g, b), x, y))
            pixels[x, y] = RED[(r, g, b)] + (a,)
    return image


def lengthen(plate: Image.Image, extra: int) -> Image.Image:
    if extra % 2 != 0:
        raise SystemExit("RAID_EXTRA must be even: the slot repeats every two pixels")
    longer = Image.new("RGBA", (plate.width + extra, plate.height), (0, 0, 0, 0))
    longer.paste(plate.crop((0, 0, RAID_FROM, plate.height)), (0, 0))
    pattern = plate.crop((RAID_FROM, 0, RAID_FROM + 2, plate.height))
    for x in range(0, extra, 2):
        longer.paste(pattern, (RAID_FROM + x, 0))
    longer.paste(plate.crop((RAID_FROM, 0, plate.width, plate.height)), (RAID_FROM + extra, 0))
    return longer


def save(plate: Image.Image, target: Path) -> None:
    plate.save(target)
    used = [colour for _, colour in plate.getcolors(65536) if colour[3] > 0]
    print("%s %dx%d, %d colours" % (target.relative_to(ROOT), plate.width, plate.height, len(used)))


def main() -> None:
    for source, target in PLATES:
        plate = recolour(Image.open(source).convert("RGBA"))
        save(plate, target)
        if target == RAID_SOURCE:
            save(lengthen(plate, RAID_EXTRA), RAID_TARGET)


if __name__ == "__main__":
    main()
