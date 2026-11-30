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

Also writes effects/balls/open/<ball item id>/: the particles of the Ball opening as a trainer sends
its Pokémon out (effect 008's `EmitterAddAll 3`, which `BtlvEffvm_GetBallParticleId` turns into
particle resource 3 + the Ball's number - 1: 6 for the Poké Ball, 27 for the Dream Ball), and
effects/balls/throw/<ball item id>/: the Ball a trainer throws, spinning where it opens (effect 008's
`EmitterAdd 48`, resource 48 + 4 x (the Ball's number - 1): 60 for the Poké Ball), and
effects/balls/land/: the dust of a Pokémon of 150 kg or more landing after it (particles 325).
"""
import shutil
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/battle/scene/effects/balls"
BALLS = ["masterball", "ultraball", "greatball", "pokeball", "safariball", "netball", "diveball", "nestball",
         "repeatball", "timerball", "luxuryball", "premierball", "duskball", "healball", "quickball", "cherishball",
         "dreamball"]
DREAM_BALL = 25
OPEN_PARTICLES = 3
LAND_PARTICLES = 325
THROW_PARTICLES = 48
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
        game_number = DREAM_BALL if name == "dreamball" else number
        particles = pokebw2 / "res/particles/btlv_effvm_particles" / ("%03d" % (OPEN_PARTICLES + game_number - 1))
        target = OUT / "open" / name
        target.mkdir(parents=True, exist_ok=True)
        for file in sorted(particles.iterdir()):
            if file.suffix in (".json", ".png"):
                shutil.copyfile(file, target / file.name)
        thrown = pokebw2 / "res/particles/btlv_effvm_particles" / ("%03d" % (THROW_PARTICLES + 4 * (game_number - 1)))
        target = OUT / "throw" / name
        target.mkdir(parents=True, exist_ok=True)
        for file in sorted(thrown.iterdir()):
            if file.suffix in (".json", ".png"):
                shutil.copyfile(file, target / file.name)
    land = OUT / "land"
    land.mkdir(parents=True, exist_ok=True)
    for file in sorted((pokebw2 / "res/particles/btlv_effvm_particles" / ("%03d" % LAND_PARTICLES)).iterdir()):
        if file.suffix in (".json", ".png"):
            shutil.copyfile(file, land / file.name)
    print("%d Ball sheets written to %s" % (len(BALLS), OUT))


if __name__ == "__main__":
    main()
