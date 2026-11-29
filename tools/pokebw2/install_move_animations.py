"""Installs move animations from the animation library outside Tessera into the project.

python3 tools/pokebw2/install_move_animations.py pokebw2 flamethrower [more ids] [--force]
python3 tools/pokebw2/install_move_animations.py essentials ember [common/<name>] [--force]
python3 tools/pokebw2/install_move_animations.py pokebw2|essentials --all | --list | --installed

The library (default ../TesseraAnimations, --library DIR) holds one folder per source, each laid out
as the project's root (made by import_move_animations.py --out):
  pokebw2/     Black 2 / White 2's animations (scenes in addons/.../animations/bw2/moves)
  essentials/  Pokémon Essentials' (the Sky base; scenes in addons/.../animations/sky/{moves,common})

Installing a move copies its scene and every file it uses: the sounds, pictures and backgrounds its
scene names (res:// paths), and for B2W2 the particle sets its emitters play
(scene/effects/bw2/particles/<n>/). An Essentials move brings its `_opp` version with it. Files
already in the project are kept, so edits made in Tessera survive; --force replaces the scene (and
only the scene) with the library's.
"""
import argparse
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ANIMATIONS = "addons/tessera_pokebw2/battle/animations"
PARTICLES = "addons/tessera_pokebw2/battle/scene/effects/bw2/particles"
SOURCES = {
    "pokebw2": ANIMATIONS + "/bw2",
    "essentials": ANIMATIONS + "/sky",
}
RES_PATH = re.compile(r'path="res://([^"]+)"')
EMIT_CALL = re.compile(r'"args": \[(\d+),[^\]]*\],\s*"method": &"emit[a-z_]*"')


def scene_path(source: str, move: str) -> str:
    folder = SOURCES[source]
    if source == "essentials" and "/" in move:
        return "%s/%s.tscn" % (folder, move)
    return "%s/moves/%s.tscn" % (folder, move)


def available(library: Path, source: str) -> list:
    base = library / source / SOURCES[source]
    found = []
    for scene in sorted(base.rglob("*.tscn")):
        relative = scene.relative_to(base).with_suffix("").as_posix()
        if relative.startswith("moves/"):
            relative = relative[len("moves/"):]
        if source == "essentials" and relative.endswith("_opp"):
            continue
        found.append(relative)
    return found


def dependencies(scene: Path) -> set:
    """The project files a scene needs: its res:// paths and its particle folders."""
    text = scene.read_text(encoding="utf-8")
    needed = set(RES_PATH.findall(text))
    for number in set(EMIT_CALL.findall(re.sub(r"\s+", " ", text))):
        needed.add("%s/%s/" % (PARTICLES, number))
    return needed


def copy(library_root: Path, relative: str, force: bool = False) -> bool:
    """Copies one file (or a folder, ending in /) from the library root into the project when it
    is missing (or with `force`). Scripts and other files the library does not hold are left alone."""
    source = library_root / relative
    target = ROOT / relative
    if relative.endswith("/"):
        if not source.is_dir():
            return False
        copied = False
        for file in sorted(source.iterdir()):
            if file.is_file() and not file.name.endswith(".import"):
                copied = copy(library_root, relative + file.name) or copied
        return copied
    if not source.is_file() or (target.exists() and not force):
        return False
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)
    return True


def install(library: Path, source: str, move: str, force: bool) -> str:
    root = library / source
    scenes = [scene_path(source, move)]
    if source == "essentials" and "/" not in move:
        opp = scene_path(source, move + "_opp")
        if (root / opp).is_file():
            scenes.append(opp)
    if not (root / scenes[0]).is_file():
        return "missing"
    files = 0
    replaced = False
    for scene in scenes:
        if (ROOT / scene).exists() and not force:
            continue
        replaced = copy(root, scene, force) or replaced
        for needed in sorted(dependencies(root / scene)):
            if copy(root, needed):
                files += 1
    if not replaced:
        return "kept"
    return "installed (%d files)" % files


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", choices=sorted(SOURCES))
    parser.add_argument("moves", nargs="*")
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--installed", action="store_true")
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--library", type=Path, default=ROOT.parent / "TesseraAnimations")
    args = parser.parse_args()
    if not (args.library / args.source).is_dir():
        sys.exit("no library at %s" % (args.library / args.source))
    moves = available(args.library, args.source)
    if args.list or args.installed:
        for move in moves:
            if not args.installed or (ROOT / scene_path(args.source, move)).exists():
                print(move)
        return
    wanted = moves if args.all else args.moves
    if not wanted:
        parser.error("name the moves, or --all")
    counts = {}
    for move in wanted:
        result = install(args.library, args.source, move, args.force)
        counts[result.split(" ")[0]] = counts.get(result.split(" ")[0], 0) + 1
        if not args.all or result.startswith("installed"):
            print("%s: %s" % (move, result))
    print(", ".join("%d %s" % (n, kind) for kind, n in sorted(counts.items())))


if __name__ == "__main__":
    main()
