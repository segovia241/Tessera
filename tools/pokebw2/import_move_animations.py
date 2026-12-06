"""Imports battle move animations as native, editable Godot scenes (an AnimationPlayer each).

python3 tools/pokebw2/import_move_animations.py bw2 flamethrower [more ids] [--force]
python3 tools/pokebw2/import_move_animations.py sky ember [more ids] [--force]
python3 tools/pokebw2/import_move_animations.py built gmaxwildfire [more ids] [--force]
python3 tools/pokebw2/import_move_animations.py bw2|sky|built --all | --list

bw2: Black 2 / White 2's own animations from the pokebw2 decompilation (../pokebw2, with
     ../NoomEngine's sequence player to render their sounds; needs ffmpeg), by Showdown move id.
sky: Pokémon Essentials animations of the Sky base (../LA BASE DE SKY), by Showdown move id
     (`ember`; `ember_opp` is its OppMove version, imported with it) or `common/<name>`.
built: moves neither has (Max Moves, Tera Blast), written for Tessera as B2W2 effect scripts
     with B2W2's own particles, backgrounds and sounds (tools/pokebw2/move_animations/built/*.s),
     made into scenes by the bw2 importer: same folder, same player.

Moves listed in tools/pokebw2/move_animations/bw2_excluded.txt are never imported from bw2 (3D
effects that do not suit the 2D stage, like Surf): import those from sky.

Options: --force rewrites scenes that already exist (they are kept by default: they may have been
edited); --pokebw2 DIR, --noom DIR and --sky DIR set the sources; --out DIR writes into DIR as if
it were the project's root (DIR/addons/tessera_pokebw2/...), to fill the animation library
outside Tessera (tools/pokebw2/install_move_animations.py installs from there).

Scenes go to addons/tessera_pokebw2/battle/animations/{bw2,sky}/moves/<id>.tscn; see
docs/dev/pokebw2/MOVE_ANIMATIONS.md.
"""
import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/battle/animations"
sys.path.insert(0, str(Path(__file__).resolve().parent))

from move_animations import bw2, sky  # noqa: E402


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("source", choices=("bw2", "sky", "built"))
    parser.add_argument("ids", nargs="*")
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--force", action="store_true")
    parser.add_argument("--pokebw2", type=Path, default=ROOT.parent / "pokebw2")
    parser.add_argument("--noom", type=Path, default=ROOT.parent / "NoomEngine")
    parser.add_argument("--sky", type=Path, default=ROOT.parent / "LA BASE DE SKY")
    parser.add_argument("--out", type=Path, default=None)
    args = parser.parse_args()
    out = OUT if args.out is None else args.out.resolve() / OUT.relative_to(ROOT)
    written = 0
    kept = 0
    if args.source == "built":
        importer = bw2.Importer(args.pokebw2, args.noom, out, args.force)
        moves = bw2.Importer.built_moves()
        if args.list:
            print("\n".join(sorted(moves)))
            return
        for move_id in (sorted(moves) if args.all else args.ids):
            if move_id not in moves:
                print("no built script for", move_id)
                continue
            source = "Tessera tools/pokebw2/move_animations/built/" + moves[move_id].name + " (B2W2 material)"
            if importer.import_move(move_id, moves[move_id], source):
                written += 1
            else:
                kept += 1
        importer.copy_assets()
        for op in sorted(importer.unsupported):
            print("not played yet: %s (%d moves)" % (op, len(importer.unsupported[op])))
    elif args.source == "bw2":
        importer = bw2.Importer(args.pokebw2, args.noom, out, args.force)
        moves = importer.moves()
        if args.list:
            print("\n".join(move_id for move_id in sorted(moves) if move_id not in bw2.excluded()))
            return
        excluded = bw2.excluded()
        ids = sorted(moves) if args.all else args.ids
        for move_id in ids:
            if move_id in excluded:
                print("%s is excluded from B2W2 (%s): %s" % (move_id, bw2.EXCLUDED.name, excluded[move_id] or "import it from sky"))
                continue
            if move_id not in moves:
                print("no B2W2 animation for", move_id)
                continue
            if importer.import_move(move_id, moves[move_id]):
                written += 1
            else:
                kept += 1
        importer.copy_assets()
        for op in sorted(importer.unsupported):
            print("not played yet: %s (%d moves)" % (op, len(importer.unsupported[op])))
    else:
        importer = sky.Importer(args.sky, out, args.force)
        entries = importer.entries()
        if args.list:
            print("\n".join(sorted(entries)))
            return
        keys = []
        if args.all:
            keys = sorted(entries)
        for name in args.ids:
            key = name if "/" in name else "moves/" + name
            found = [item for item in (key, key + "_opp") if item in entries]
            if not found:
                print("no Essentials animation for", name)
            keys.extend(found)
        for key in keys:
            if importer.import_animation(key, entries[key]):
                written += 1
            else:
                kept += 1
        for name in sorted(set(importer.missing)):
            print("missing file:", name)
    print("%s: %d scenes written, %d kept (use --force to rewrite them)" % (args.source, written, kept))


if __name__ == "__main__":
    main()
