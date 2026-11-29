"""Builds the battle's Black 2 / White 2 effects from pokebw2 with NoomEngine's extractor
(NoomEngine/tools/battle/build_bw2_effects.py: it parses the effect scripts of
res/battle/animations/effects/NNN.s and projects their emitters as btlv_effvm.c does).

python3 tools/pokebw2/import_battle_effects.py [path to pokebw2] [path to NoomEngine]     (needs ffmpeg)

Writes under addons/tessera_pokebw2/battle/scene/effects/bw2/:
- bw2_effects.json: id -> {"effect": NNN, "commands": [...]} for EFFECTS, which adds to NoomEngine's
  (the weather that starts and the stat stage going up or down, 048 and 049) the two the bag and
  held items play: use_item (045, BtlServerFlow: an item of the bag used on a Pokémon) and heal
  (046, the item handlers' HP recovery).
  The seven status effects are those `ServerControl_AddCondition` plays as a Pokémon falls asleep
  (037), is poisoned (038), burnt (039), frozen (040), paralysed (041), confused (042) or
  infatuated (043); B2W2 plays them again when the status stops its move or hurts it.
  The seven trap effects are those `ConditionEndTurnBind` plays each turn on a Pokémon a move holds
  (069 Bind, 070 Wrap, 071 Fire Spin, 072 Magma Storm, 073 Clamp, 074 Whirlpool, 075 Sand Tomb).
  A sound is ["se", name, pan, volume, delay, pitch]: the delay in steps and the pitch in 64ths of
  a semitone are read from the script here (the extractor leaves them out).
- particles/<N>/: the SPL particles those scripts emit, copied as they are.
- sfx/<name>.ogg: their sounds, rendered whole by NoomEngine's sequence player.
"""
import importlib.util
import json
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/battle/scene/effects/bw2"
EFFECTS = {"use_item": 45, "heal": 46, "stat_up": 48, "stat_down": 49, "rain": 55, "hail": 56, "sandstorm": 57, "sun": 58,
           "status_slp": 37, "status_psn": 38, "status_brn": 39, "status_frz": 40, "status_par": 41,
           "status_confusion": 42, "status_attract": 43,
           "trap_bind": 69, "trap_wrap": 70, "trap_firespin": 71, "trap_magmastorm": 72, "trap_clamp": 73,
           "trap_whirlpool": 74, "trap_sandtomb": 75}


def add_sound_timing(commands: list, script: Path) -> None:
    """NoomEngine's extractor keeps a `PlaySE`'s sound, pan and volume: its delay in steps and
    its pitch (64ths of a semitone) are added, so ["se", name, pan, volume, delay, pitch].
    Confusion's five chirps are one sound played every 15 steps."""
    timing = []
    for line in script.read_text(encoding="utf-8").splitlines():
        line = line.split("//")[0].strip()
        if line.startswith("PlaySE "):
            args = [part.strip() for part in line[len("PlaySE "):].split(",")]
            timing.append((int(args[3], 0), int(args[4], 0)))
    sounds = [command for command in commands if command[0] == "se"]
    if len(sounds) != len(timing):
        raise SystemExit("%s: %d sounds extracted, %d in the script" % (script.name, len(sounds), len(timing)))
    for command, (delay, pitch) in zip(sounds, timing):
        command.extend([delay, pitch])


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    noom = Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT.parent / "NoomEngine"
    sys.path.insert(0, str(noom / "tools/rpg"))
    sys.argv = [sys.argv[0], str(pokebw2)]
    spec = importlib.util.spec_from_file_location("build_bw2_effects", noom / "tools/battle/build_bw2_effects.py")
    extractor = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(extractor)
    from nds_sseq import render
    data = {}
    particles = set()
    sounds = set()
    for name, number in EFFECTS.items():
        commands, used_particles, used_sounds = extractor.parse(number)
        add_sound_timing(commands, pokebw2 / "res/battle/animations/effects" / ("%03d.s" % number))
        data[name] = {"effect": number, "commands": commands}
        particles |= used_particles
        sounds |= used_sounds
    for number in sorted(particles):
        source = pokebw2 / "res/particles/btlv_effvm_particles" / str(number)
        target = OUT / "particles" / str(number)
        target.mkdir(parents=True, exist_ok=True)
        for file in sorted(source.iterdir()):
            if file.suffix in (".json", ".png"):
                shutil.copyfile(file, target / file.name)
    for sound in sorted(sounds):
        target = OUT / "sfx" / (sound + ".ogg")
        if not target.exists():
            render(str(pokebw2 / "res/sound"), sound, str(target), "se", one_shot=True)
    with open(OUT / "bw2_effects.json", "w", encoding="utf-8") as file:
        json.dump(data, file, ensure_ascii=False, indent=1)
        file.write("\n")
    print("effects:", ", ".join(EFFECTS), "| particles:", sorted(particles), "| sounds:", sorted(sounds))


if __name__ == "__main__":
    main()
