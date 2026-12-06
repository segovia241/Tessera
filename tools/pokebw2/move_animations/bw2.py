"""Black 2 / White 2 move animations (pokebw2's res/battle/animations/moves/*.s, the scripts of the
battle effect VM, btlv_effvm.c) -> one Godot scene per move.

Each script variant becomes an animation (`variant_0`, `variant_1`...) of the scene's
AnimationPlayer, made of method keys on the scene root (`TBw2MoveAnimation`), in tracks by kind of
command (camera, fades, Pokémon, particles, sounds, commands not played yet, and the script's
waits last). A key stands at the frame the VM would run its command (60 frames per second; a command
takes one frame while the script yields, `SetYield`). `Wait` becomes a `wait_for` key followed by
an estimated gap: the player waits there until the camera, the particles, the fades and the
Pokémon are really done and then goes on from the next key, so the gap is only what the editor
shows. A sound's delay is an argument of its key, not a later key: it goes by during a wait.
"""
import json
import re
import shutil
from pathlib import Path

from . import tscn

SCRIPT = "res://addons/tessera_pokebw2/battle/animations/bw2/t_bw2_move_animation.gd"
SOUNDS = "res://addons/tessera_pokebw2/battle/scene/effects/bw2/sfx"
BACKGROUNDS = "res://addons/tessera_pokebw2/battle/scene/effects/bw2/bg"
FX = 4096.0
FPS = 60.0
SOUND_SECONDS = 20.0
EXCLUDED = Path(__file__).resolve().parent / "bw2_excluded.txt"
BUILT = Path(__file__).resolve().parent / "built"

TARGETS = {14: "attacker", 15: "attacker_partner", 16: "defender", 17: "defender_partner", 18: "all",
           19: "player_side", 20: "enemy_side"}
EMIT = {9: "attacker", 10: "attacker_mirrored", 11: "defender", 12: "defender_mirrored"}
# Wait kinds that end with the camera, the Pokémon, the particles, a fade or a sound.
WAIT_CAMERA, WAIT_PARTICLES, WAIT_MCSS = 1, 2, 3
SOUND_WAITS = (10, 11, 12, 13, 14, 15)
TRACKS = ("camera", "fade", "background", "pokemon", "particles", "sound", "unsupported", "flow")


def excluded() -> dict:
    """The moves `bw2_excluded.txt` keeps out of the B2W2 import, each with its reason."""
    found = {}
    for line in EXCLUDED.read_text(encoding="utf-8").splitlines():
        move_id, _, reason = line.partition("#")
        if move_id.strip():
            found[move_id.strip()] = reason.strip()
    return found


class Group:
    """The method tracks of one kind of command. A track holds one key at a time, so commands of
    the same frame go to further tracks of the group."""

    def __init__(self) -> None:
        self.tracks = []

    def call(self, time: float, method: str, *args) -> None:
        for track in self.tracks:
            if all(abs(key_time - time) > 0.0001 for key_time, _ in track.keys):
                track.call(time, method, *args)
                return
        self.tracks.append(tscn.Track("method", "."))
        self.tracks[-1].call(time, method, *args)


class Importer:
    def __init__(self, pokebw2: Path, noom: Path, out: Path, force: bool) -> None:
        self.pokebw2 = pokebw2
        self.noom = noom
        self.out = out
        self.force = force
        self.constants = {"FALSE": 0, "TRUE": 1}
        self.particles_used = set()
        self.sounds_used = set()
        self.backgrounds_used = set()
        self.unsupported = {}
        self._particle_cache = {}
        set_re = re.compile(r"^\s*\.set\s+([A-Z0-9_]+),\s*(\S+)")
        for line in (pokebw2 / "include/asm/btlv_effvm.inc").read_text(encoding="utf-8").splitlines():
            found = set_re.match(line)
            if found:
                self.constants[found.group(1)] = self.value(found.group(2))

    def value(self, token: str):
        token = token.strip()
        if token in self.constants:
            return self.constants[token]
        if re.match(r"^-?(0x[0-9a-fA-F]+|\d+)$", token):
            return int(token, 0)
        return token

    @staticmethod
    def built_moves() -> dict:
        """Showdown id -> script of the moves B2W2 does not have, written for Tessera in its effect
        VM's language with its own particles, backgrounds and sounds (`built/*.s`)."""
        return {path.stem.replace("_", ""): path for path in sorted(BUILT.glob("*.s"))}

    def moves(self) -> dict:
        """Showdown id (the file name without underscores) -> script path."""
        found = {}
        for path in sorted((self.pokebw2 / "res/battle/animations/moves").glob("*.s")):
            found[path.stem.replace("_", "")] = path
        return found

    def parse(self, path: Path):
        commands = []
        labels = {}
        variants = []
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.split("//")[0].strip()
            if not line or line.startswith((".", "#")):
                continue
            if line.endswith(":"):
                labels[line[:-1]] = len(commands)
                continue
            op, _, rest = line.partition(" ")
            args = [self.value(token) for token in rest.split(",")] if rest.strip() else []
            if op == "ScriptHeader":
                continue
            if op == "ScriptVariant":
                variants.append(args[0])
                continue
            commands.append((op, args))
        return commands, labels, variants

    def import_move(self, move_id: str, path: Path, source: str = "") -> bool:
        commands, labels, variants = self.parse(path)
        scene = tscn.Scene(path.stem.title().replace("_", ""), "Node2D")
        scene.root_props.append(("script", scene.ext_resource("Script", SCRIPT)))
        scene.root_props.append(("source", source if source else "pokebw2 res/battle/animations/moves/" + path.name))
        for index, label in enumerate(variants):
            scene.animations.append(self.build(scene, "variant_%d" % index, commands, labels, labels.get(label, 0), move_id))
        return tscn.write_scene(self.out / "bw2/moves" / (move_id + ".tscn"), scene, self.force)

    def particle(self, number: int) -> list:
        if number not in self._particle_cache:
            path = self.pokebw2 / "res/particles/btlv_effvm_particles" / str(number) / "particles.json"
            self._particle_cache[number] = json.loads(path.read_text(encoding="utf-8"))["emitters"] if path.exists() else []
        return self._particle_cache[number]

    def emitter_frames(self, number: int, index: int, life_scale: int) -> int:
        """An upper estimate of how long an emitter and its particles live (lib/spl)."""
        emitters = self.particle(number)
        if index < 0 or index >= len(emitters):
            return 0
        header = emitters[index]
        life_time = int(header.get("emitterLifeTime", 0))
        if life_time == 0 or not header.get("autoTerminate", True):
            return 0
        life = int(header.get("particleLifeTime", 1))
        if life_scale:
            life = (life * life_scale) >> 12
        child = header.get("childResource")
        child_life = int(child.get("lifeTime", 0)) + 1 if child else 0
        return int(header.get("startDelay", 0)) + life_time + life + child_life + 3

    def build(self, scene: tscn.Scene, name: str, commands: list, labels: dict, start: int, move_id: str) -> tscn.Animation:
        tracks = {key: Group() for key in TRACKS}
        busy = {"camera": 0, "mcss": 0, "particles": 0, "fade": 0, "sound": 0}
        frame = 0
        yields = True
        pc = start
        guard = 0
        ended = False

        def at(offset: int = 0) -> float:
            return (frame + offset) / FPS

        def who(code):
            return tscn.Name(TARGETS[code]) if code in TARGETS else code

        def emit_code(code):
            return tscn.Name(EMIT[code]) if code in EMIT else code

        def tween_frames(kind: int, frames: int, wait: int, times: int) -> int:
            if kind in (2, 3):
                return frames * (wait + 1) * max(times, 1) * (2 if kind == 2 else 4)
            return frames * (wait + 1) if kind in (1, 4, 5) else 0

        def color(bgr: int) -> tscn.Raw:
            return tscn.color((bgr & 31) / 31.0, ((bgr >> 5) & 31) / 31.0, ((bgr >> 10) & 31) / 31.0)

        while pc < len(commands) and guard < 4000:
            guard += 1
            op, a = commands[pc]
            pc += 1
            if op == "End":
                tracks["flow"].call(at(), "end")
                ended = True
                break
            if op == "Wait":
                kind = a[0]
                tracks["flow"].call(at(), "wait_for", kind)
                keys = ["camera", "mcss", "particles", "fade"]
                if kind == WAIT_CAMERA:
                    keys = ["camera"]
                elif kind == WAIT_PARTICLES:
                    keys = ["particles"]
                elif kind == WAIT_MCSS:
                    keys = ["mcss"]
                elif kind in SOUND_WAITS:
                    keys = ["sound"]
                elif kind != 0:
                    keys = ["fade"]
                frame = max(frame + 1, max(busy[key] for key in keys))
                continue
            if op == "WaitFrames":
                frame += max(1, a[0])
                continue
            if op == "SetYield":
                yields = bool(a[0])
                frame += 1 if yields else 0
                continue
            if op == "Jump":
                pc = labels.get(a[0], len(commands))
                continue
            if op == "ParticleLoad":
                frame += 2
                continue
            if op == "CameraMovePreset":
                tracks["camera"].call(at(), "camera_preset", a[0], a[1], a[2], a[3], a[4])
                steps = a[2] if a[4] == 0 or a[4] > a[2] else 2 * a[2] - a[4] + 1
                busy["camera"] = max(busy["camera"], frame + (steps * (a[3] + 1) if a[0] == 1 else 0))
            elif op == "CameraMove":
                tracks["camera"].call(at(), "camera_move", a[0], tscn.vec3(a[1] / FX, a[2] / FX, a[3] / FX),
                                      tscn.vec3(a[4] / FX, a[5] / FX, a[6] / FX), a[7], a[8], a[9])
                steps = a[7] if a[9] == 0 or a[9] > a[7] else 2 * a[7] - a[9] + 1
                busy["camera"] = max(busy["camera"], frame + steps * (a[8] + 1))
            elif op == "CameraShake":
                tracks["camera"].call(at(), "camera_shake", a[0], a[1] / FX, a[3], a[4], a[5])
                busy["camera"] = max(busy["camera"], frame + a[3] * 4 * max(a[5], 1) * (a[4] + 1))
            elif op == "PaletteFade":
                tracks["fade"].call(at(), "stage_fade", a[0], a[1], a[2], a[3], color(a[4]))
                busy["fade"] = max(busy["fade"], frame + (abs(a[2] - a[1]) + 1) * (a[3] + 1))
            elif op == "McssPalFade":
                tracks["fade"].call(at(), "mon_fade", who(a[0]), a[1], a[2], a[3], color(a[4]))
                busy["mcss"] = max(busy["mcss"], frame + (abs(a[2] - a[1]) + 1) * (a[3] + 1))
            elif op in ("McssMoveXY", "McssScale"):
                method = "mon_move" if op == "McssMoveXY" else "mon_scale"
                tracks["pokemon"].call(at(), method, who(a[0]), a[1], tscn.vec2(a[2] / FX, a[3] / FX), a[4], a[5], a[6])
                busy["mcss"] = max(busy["mcss"], frame + tween_frames(a[1], a[4], a[5], a[6]))
            elif op == "McssRotate":
                tracks["pokemon"].call(at(), "mon_rotate", who(a[0]), a[1], a[2] * 360.0 / 65536.0, a[3], a[4], a[5])
                busy["mcss"] = max(busy["mcss"], frame + tween_frames(a[1], a[3], a[4], a[5]))
            elif op == "McssAlpha":
                tracks["pokemon"].call(at(), "mon_alpha", who(a[0]), a[1], a[2] / 31.0, a[3], a[4], a[5])
                busy["mcss"] = max(busy["mcss"], frame + tween_frames(a[1], a[3], a[4], a[5]))
            elif op == "McssSetVanish":
                tracks["pokemon"].call(at(), "mon_pause", who(a[0]), bool(a[1]))
            elif op == "McssSetMode":
                tracks["pokemon"].call(at(), "mon_vanish", who(a[0]), a[1])
            elif op == "McssSetValue":
                tracks["pokemon"].call(at(), "shadow_vanish", who(a[0]), bool(a[1]))
            elif op in ("EmitterAdd", "EmitterAddOrtho"):
                self.particles_used.add(a[0])
                to = a[2] if a[3] == 8 else a[3]
                if op == "EmitterAdd":
                    tracks["particles"].call(at(), "emit", a[0], a[1], emit_code(a[2]), emit_code(to), a[4] / FX,
                                             a[7] / FX, a[8] / FX, a[9] / FX, a[10] / FX)
                else:
                    tracks["particles"].call(at(), "emit_ortho", a[0], a[1], emit_code(a[2]), emit_code(to),
                                             tscn.vec3(a[4] / FX, a[5] / FX, a[6] / FX), a[7] / FX, a[8] / FX, a[9] / FX, a[10] / FX)
                busy["particles"] = max(busy["particles"], frame + self.emitter_frames(a[0], a[1], a[8]))
            elif op == "EmitterAddAt":
                self.particles_used.add(a[0])
                tracks["particles"].call(at(), "emit_at", a[0], a[1], tscn.vec3(a[2] / FX, a[3] / FX, a[4] / FX),
                                         tscn.vec3(a[5] / FX, a[6] / FX, a[7] / FX), a[8] / FX, a[11] / FX, a[12] / FX, a[13] / FX, a[14] / FX)
                busy["particles"] = max(busy["particles"], frame + self.emitter_frames(a[0], a[1], a[12]))
            elif op in ("EmitterMove", "EmitterMoveOrtho"):
                self.particles_used.add(a[0])
                tracks["particles"].call(at(), "emit_moving", a[0], a[1], a[2], emit_code(a[3]), emit_code(a[4]), a[5] / FX,
                                         a[6] >> 12, a[7] / FX, a[8] / FX, a[9] / FX, a[10] / FX, op == "EmitterMoveOrtho")
                busy["particles"] = max(busy["particles"], frame + max(self.emitter_frames(a[0], a[1], a[8]), a[6] >> 12))
            elif op == "LoadBg":
                self.backgrounds_used.add(a[0])
                tracks["background"].call(at(), "bg_load", scene.ext_resource("Texture2D", "%s/%03d.png" % (BACKGROUNDS, a[0])))
            elif op == "SetVanish" and a[0] in (0, 1, 2):
                tracks["background"].call(at(), "set_vanish", a[0], bool(a[1]))
            elif op == "BgMove" and a[0] in (0, 1, 4):
                tracks["background"].call(at(), "bg_move", a[0], a[1], a[2], a[3], a[4])
            elif op == "BgWave":
                tracks["background"].call(at(), "bg_wave", a[0], a[1] / FX, a[2], a[3], a[4], a[5])
            elif op == "ParticleDelete":
                tracks["particles"].call(at(), "particle_delete", a[0])
            elif op == "PlaySE" and str(a[0]) == "0":
                pass  # sequence 0: no sound
            elif op == "PlaySE":
                sound = str(a[0]).removeprefix("SEQ_SE_").lower()
                self.sounds_used.add(sound)
                stream = scene.ext_resource("AudioStream", "%s/%s.ogg" % (SOUNDS, sound))
                tracks["sound"].call(at(), "sound", stream, a[1], who(a[2]) if a[2] > 2 else a[2], a[4], a[5], a[3])
                busy["sound"] = max(busy["sound"], frame + a[3] + 30)
            elif op == "MoveSE":
                tracks["sound"].call(at(), "sound_slide", a[0], a[1], a[2], a[3], a[4], a[6], a[7], a[8], a[5])
                busy["sound"] = max(busy["sound"], frame + a[5] + a[6] * (a[7] + 1))
            elif op == "PanSE":
                tracks["sound"].call(at(), "sound_pan", a[0], a[1], who(a[2]), who(a[3]), a[5], a[6], a[7], a[4])
            elif op == "StopSE":
                tracks["sound"].call(at(), "sound_stop", a[0])
            else:
                text = op + (" " + ", ".join(str(item) for item in a) if a else "")
                tracks["unsupported"].call(at(), "note", text)
                self.unsupported.setdefault(op, set()).add(move_id)
            if yields:
                frame += 1
        if not ended:
            tracks["flow"].call(at(), "end")
        animation = tscn.Animation(name, (frame + 1) / FPS, 1.0 / FPS)
        animation.tracks = [track for key in TRACKS for track in tracks[key].tracks]
        return animation

    def render_background(self, number: int, target: Path) -> None:
        """An effect background (`LoadBg`: files `number` the map, +1 its tiles and +2 its palette,
        loaded from colour 0x80 on) drawn whole, 512x512: the map is stored as screens of 32x32
        tiles, left to right and top to bottom."""
        from PIL import Image
        import struct
        source = self.pokebw2 / "res/graphics/btlv_effvm_bg"
        data = (source / ("%03d.nscr" % number)).read_bytes()
        width, height = struct.unpack_from("<HH", data, 24)
        entries = struct.unpack_from("<%dH" % ((len(data) - 36) // 2), data, 36)
        tiles = Image.open(source / ("%03d.png" % (number + 1)))
        pixels = tiles.load()
        colors = [tuple(int(part) for part in line.split()) for line in (source / ("%03d.pal" % (number + 2))).read_text().splitlines()[3:] if line.strip()]
        image = Image.new("RGB", (width, height))
        out = image.load()
        columns = tiles.width // 8
        for index, entry in enumerate(entries[:(width // 8) * (height // 8)]):
            tile, flip_x, flip_y, row = entry & 0x3ff, entry & 0x400, entry & 0x800, entry >> 12
            block, cell = index // 1024, index % 1024
            left, top = (block % (width // 256)) * 256 + (cell % 32) * 8, (block // (width // 256)) * 256 + (cell // 32) * 8
            for y in range(8):
                for x in range(8):
                    value = pixels[(tile % columns) * 8 + (7 - x if flip_x else x), (tile // columns) * 8 + (7 - y if flip_y else y)]
                    color = (row - 8) * 16 + value
                    out[left + x, top + y] = colors[color] if value and 0 <= color < len(colors) else (0, 0, 0)
        # A background one screen wide or tall has only that screen's edge repeated in the next
        # ones: it is cut to the screen, so that it repeats as it does on the DS.
        if width > 256 and not image.crop((288, 0, width - 32, height)).getbbox():
            image = image.crop((0, 0, 256, height))
        if height > 256 and not image.crop((0, 288, image.width, height - 32)).getbbox():
            image = image.crop((0, 0, image.width, 256))
        target.parent.mkdir(parents=True, exist_ok=True)
        image.save(target)

    def copy_assets(self) -> None:
        """The particles the imported scripts emit, as they are, and their sounds rendered whole by
        NoomEngine's sequence player (needs ffmpeg)."""
        effects = self.out.parent / "scene/effects/bw2"
        for number in sorted(self.particles_used):
            source = self.pokebw2 / "res/particles/btlv_effvm_particles" / str(number)
            target = effects / "particles" / str(number)
            if not source.is_dir():
                continue
            target.mkdir(parents=True, exist_ok=True)
            for file in sorted(source.iterdir()):
                if file.suffix in (".json", ".png") and not (target / file.name).exists():
                    shutil.copyfile(file, target / file.name)
        for number in sorted(self.backgrounds_used):
            target = effects / "bg" / ("%03d.png" % number)
            if not target.exists():
                self.render_background(number, target)
        missing = [sound for sound in sorted(self.sounds_used) if not (effects / "sfx" / (sound + ".ogg")).exists()]
        if not missing:
            return
        import sys
        sys.path.insert(0, str(self.noom / "tools/rpg"))
        import nds_sseq
        run_tracks = nds_sseq.run_tracks

        def run_tracks_capped(cmds, labels, max_tick):
            """A looping effect (Surf's waves) never ends, and rendered whole it takes all the
            memory: its notes are cut at SOUND_SECONDS (the script stops it long before)."""
            notes, tracks, tempos, loop = run_tracks(cmds, labels, max_tick)
            to_sec = nds_sseq.tick_to_sec_fn(tempos)
            kept = []
            for (tick, key, velocity, duration, track) in notes:
                if to_sec(tick) >= SOUND_SECONDS:
                    continue
                if to_sec(tick + duration) > SOUND_SECONDS:
                    low, high = 1, duration
                    while low < high:
                        middle = (low + high + 1) // 2
                        if to_sec(tick + middle) > SOUND_SECONDS:
                            high = middle - 1
                        else:
                            low = middle
                    duration = low
                kept.append((tick, key, velocity, duration, track))
            return kept, tracks, tempos, loop

        nds_sseq.run_tracks = run_tracks_capped
        try:
            for sound in missing:
                if not (self.pokebw2 / "res/sound/sequences/se" / sound / "data.json").is_file():
                    print("no B2W2 sound %s" % sound)
                    continue
                nds_sseq.render(str(self.pokebw2 / "res/sound"), sound, str(effects / "sfx" / (sound + ".ogg")), "se", one_shot=True)
        finally:
            nds_sseq.run_tracks = run_tracks
