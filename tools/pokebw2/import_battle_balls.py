"""Builds the battle's Poké Ball sprites from pokebw2's battle effect archive (res/graphics/btlv_effvm_bg).

python3 tools/pokebw2/import_battle_balls.py [path to pokebw2]

Writes addons/tessera_pokebw2/battle/scene/effects/balls/<ball item id>.png: the Ball of a capture
(effect 009's `BallAdd`: the cells of 231.ncer drawn from the Ball's own tiles, file 231 + 2 x its
number, in that file's palette), its 17 cells of 32x32 in a row:
0 at rest; 1 to 7 a forward roll (animation 4 of 232.nanr, played as it falls: 1..7 then 0, four
frames each); 8 and 9 tilted; 10 open; 11 to 13 rocking to one side and 14 to 16 to the other (the
three shakes, animations 1 to 3). `TBattleEffects` holds the animations' frames.
The Balls are numbered as the game numbers them (`PML_ItemGetMonsBallID`); the Dream Ball is
sprite 17. A Ball without a sprite of its own shows the Poké Ball's, as the game does.
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/battle/scene/effects/balls"
BALLS = ["masterball", "ultraball", "greatball", "pokeball", "safariball", "netball", "diveball", "nestball",
         "repeatball", "timerball", "luxuryball", "premierball", "duskball", "healball", "quickball", "cherishball",
         "dreamball"]
CELL = 32
CELLS = 17


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    source = pokebw2 / "res/graphics/btlv_effvm_bg"
    OUT.mkdir(parents=True, exist_ok=True)
    for number, name in enumerate(BALLS, start=1):
        tiles = Image.open(source / ("%d.png" % (231 + 2 * number)))
        colors = tiles.getpalette()
        pixels = tiles.load()
        sheet = Image.new("RGBA", (CELL * CELLS, CELL), (0, 0, 0, 0))
        out = sheet.load()
        for cell in range(CELLS):
            for y in range(CELL):
                for x in range(CELL):
                    index = pixels[x, cell * CELL + y]
                    if index:
                        out[cell * CELL + x, y] = (colors[index * 3], colors[index * 3 + 1], colors[index * 3 + 2], 255)
        sheet.save(OUT / (name + ".png"))
    print("%d Ball sheets written to %s" % (len(BALLS), OUT))


if __name__ == "__main__":
    main()
