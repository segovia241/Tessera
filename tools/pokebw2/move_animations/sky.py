"""Pokémon Essentials battle animations (the Sky base's Data/PkmnAnimations.rxdata) -> one Godot
scene per animation.

An animation is a list of frames played at 20 frames per second; a frame is a list of cels (a
192x192 pattern of the animation's sheet, or the user's / the target's own sprite) with position,
zoom, angle, mirror, opacity, blend, colour, tone, priority and focus. Each cel becomes a Sprite2D
(`TSkyCell`) and each of those values a track of the scene's AnimationPlayer (`play`), in
Essentials' own 512x384 coordinates: the scene plays as it is in the editor, and in battle
`TSkyMoveAnimation` moves each cel to where the user and the target really are. Sounds and
background / foreground changes are method keys on the scene root.
"""
import re
import shutil
import struct
from pathlib import Path

from . import ruby_marshal, tscn

SCRIPT = "res://addons/tessera_pokebw2/battle/animations/sky/t_sky_move_animation.gd"
CELL_SCRIPT = "res://addons/tessera_pokebw2/battle/animations/sky/t_sky_cell.gd"
RES = "res://addons/tessera_pokebw2/battle/animations/sky"
FPS = 20.0
PATTERN_SIZE = 192
COLUMNS = 5
X, Y, ZOOM_X, ANGLE, MIRROR, BLEND, VISIBLE, PATTERN, OPACITY = range(9)
ZOOM_Y, COLOR, TONE, PRIORITY, FOCUS = 11, 12, 16, 25, 26
USER_POINT = (128, 224)
TARGET_POINT = (384, 96)
# The values a TSkyCell has without being told (written as tscn.gd does).
DEFAULTS = {"position": "Vector2(0, 0)", "scale": "Vector2(1, 1)", "rotation_degrees": "0", "flip_h": "false",
            "modulate": "Color(1, 1, 1, 1)", "blend": "0", "tint": "Color(0, 0, 0, 0)", "tone": "Vector4(0, 0, 0, 0)",
            "priority": "1", "focus": "4", "frame": "0"}
IMAGE_TYPES = (".png", ".gif", ".jpg", ".jpeg", ".bmp")
SOUND_TYPES = (".ogg", ".wav", ".mp3")


def safe(name: str) -> str:
    return re.sub(r"[^0-9a-z]+", "_", name.lower()).strip("_") or "unnamed"


def at(cel: list, index: int, default=0):
    return cel[index] if index < len(cel) and cel[index] is not None else default


class Importer:
    def __init__(self, base: Path, out: Path, force: bool) -> None:
        self.base = base
        self.out = out / "sky"
        self.force = force
        self.missing = []
        self._files = {}
        root = ruby_marshal.load(base / "Data/PkmnAnimations.rxdata")
        self.animations = root.get("array") or root.value or []

    def entries(self) -> dict:
        """Scene path (relative to the output folder, without extension) -> animation."""
        found = {}
        for animation in self.animations:
            if animation is None:
                continue
            name = str(animation.get("name") or "").strip()
            kind, _, rest = name.partition(":")
            rest = safe(rest.replace(":", "_")).replace("_", "") if rest else ""
            if not rest or kind not in ("Move", "OppMove", "Common"):
                continue
            key = {"Move": "moves/" + rest, "OppMove": "moves/" + rest + "_opp", "Common": "common/" + rest}[kind]
            number = 2
            unique = key
            while unique in found:
                unique = "%s_%d" % (key, number)
                number += 1
            found[unique] = animation
        return found

    def find(self, folder: str, name: str, types: tuple):
        """A file of the base by name, whatever its case and with or without its extension."""
        if folder not in self._files:
            self._files[folder] = {}
            for path in sorted((self.base / folder).rglob("*")):
                if path.is_file():
                    self._files[folder].setdefault(path.name.lower(), path)
                    self._files[folder].setdefault(path.stem.lower(), path)
        wanted = name.replace("\\", "/").split("/")[-1].lower()
        path = self._files[folder].get(wanted)
        if path is None and "." in wanted:
            path = self._files[folder].get(wanted.rsplit(".", 1)[0])
        return path if path is not None and path.suffix.lower() in types else None

    def asset(self, folder: str, name: str, types: tuple, target: str):
        """Copies a file of the base next to the scenes and returns its resource path."""
        source = self.find(folder, name, types)
        if source is None:
            self.missing.append("%s/%s" % (folder, name))
            return None
        file_name = safe(source.stem) + source.suffix.lower()
        destination = self.out / target / file_name
        if not destination.exists():
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, destination)
        return "%s/%s/%s" % (RES, target, file_name), source

    def import_animation(self, key: str, animation) -> bool:
        frames = animation.get("array") or animation.value or []
        scene = tscn.Scene(key.split("/")[-1].title().replace("_", ""), "Node2D")
        scene.root_props.append(("script", scene.ext_resource("Script", SCRIPT)))
        scene.root_props.append(("source", "Essentials " + str(animation.get("name"))))
        hue = float(animation.get("hue") or 0)
        if hue:
            scene.root_props.append(("hue", hue))
        cell_script = scene.ext_resource("Script", CELL_SCRIPT)
        sheet = None
        rows = 1
        graphic = str(animation.get("graphic") or "")
        if graphic:
            copied = self.asset("Graphics/Animations", graphic, IMAGE_TYPES, "graphics")
            if copied is not None:
                sheet = scene.ext_resource("Texture2D", copied[0])
                with open(copied[1], "rb") as file:
                    header = file.read(24)
                rows = max(1, -(-struct.unpack(">I", header[20:24])[0] // PATTERN_SIZE)) if header[:4] == b"\x89PNG" else 1
        play = tscn.Animation("play", max(len(frames), 1) / FPS, 1.0 / FPS)
        scene.node("Cells", "Node2D", ".", [])
        count = max([len(frame) for frame in frames if frame] + [0])
        for index in range(count):
            cels = [frame[index] if frame and index < len(frame) else None for frame in frames]
            if not any(cel is not None for cel in cels):
                continue
            if index < 2:
                self.battler_cell(scene, play, index, cels, cell_script)
            else:
                self.cell(scene, play, index, cels, cell_script, sheet, rows)
        sound = tscn.Track("method", ".")
        layers = tscn.Track("method", ".")
        for timing in animation.get("timing") or []:
            time = int(timing.get("frame") or 0) / FPS
            kind = int(timing.get("timingType") or 0)
            name = str(timing.get("name") or "")
            if kind == 0:
                copied = self.asset("Audio/SE", name, SOUND_TYPES, "audio") if name else None
                if copied is not None:
                    sound.call(time, "sound", scene.ext_resource("AudioStream", copied[0]), int(timing.get("volume") or 80), int(timing.get("pitch") or 100))
                elif not name:
                    sound.call(time, "cry", int(timing.get("volume") or 80), int(timing.get("pitch") or 100))
                continue
            values = [timing.get("bgX"), timing.get("bgY"), timing.get("opacity"), timing.get("colorRed"), timing.get("colorGreen"), timing.get("colorBlue"), timing.get("colorAlpha")]
            if kind in (1, 3):
                copied = self.asset("Graphics/Animations", name, IMAGE_TYPES, "graphics") if name else None
                texture = scene.ext_resource("Texture2D", copied[0]) if copied is not None else None
                layers.call(time, "set_layer", kind == 3, texture, *values)
            else:
                layers.call(time, "change_layer", kind == 4, int(timing.get("duration") or 5), *values)
        play.tracks.extend(track for track in (sound, layers) if track.keys)
        scene.animations.append(play)
        return tscn.write_scene(self.out / (key + ".tscn"), scene, self.force)

    def values(self, cel) -> dict:
        zoom_x = at(cel, ZOOM_X, 100)
        return {
            "position": tscn.vec2(at(cel, X), at(cel, Y)),
            "scale": tscn.vec2(zoom_x / 100.0, at(cel, ZOOM_Y, zoom_x) / 100.0),
            "rotation_degrees": float(-at(cel, ANGLE)),
            "flip_h": at(cel, MIRROR) > 0,
            "modulate": tscn.color(1, 1, 1, at(cel, OPACITY, 255) / 255.0),
            "blend": int(at(cel, BLEND)),
            "tint": tscn.color(at(cel, COLOR) / 255.0, at(cel, COLOR + 1) / 255.0, at(cel, COLOR + 2) / 255.0, at(cel, COLOR + 3) / 255.0),
            "tone": tscn.vec4(at(cel, TONE) / 255.0, at(cel, TONE + 1) / 255.0, at(cel, TONE + 2) / 255.0, at(cel, TONE + 3) / 255.0),
            "priority": int(at(cel, PRIORITY, 1)),
            "focus": int(at(cel, FOCUS, 4)),
        }

    def tracks(self, scene: tscn.Scene, play: tscn.Animation, path: str, cels: list, props: list, frame_key: bool) -> None:
        """One track per value that changes; a value that never does is a property of the node."""
        tracks = {}
        visible = tscn.Track("value", path + ":visible")
        for number, cel in enumerate(cels):
            time = number / FPS
            shown = cel is not None and at(cel, VISIBLE, 1) == 1
            visible.key(time, shown)
            if cel is None:
                continue
            values = self.values(cel)
            if frame_key:
                values["frame"] = max(0, int(at(cel, PATTERN)))
            for key, value in values.items():
                tracks.setdefault(key, tscn.Track("value", "%s:%s" % (path, key))).key(time, value)
        props.append(("visible", False))
        for key, track in tracks.items():
            if len(track.keys) == 1:
                if tscn.gd(track.keys[0][1]) != DEFAULTS.get(key):
                    props.append((key, track.keys[0][1]))
            else:
                play.tracks.append(track)
        play.tracks.append(visible)

    def cell(self, scene: tscn.Scene, play: tscn.Animation, index: int, cels: list, script, sheet, rows: int) -> None:
        name = "Cell%d" % index
        props = [("script", script)]
        if sheet is not None:
            props += [("texture", sheet), ("hframes", COLUMNS), ("vframes", rows)]
        limit = COLUMNS * rows - 1
        for cel in cels:
            if cel is not None and at(cel, PATTERN) > limit:
                cel[PATTERN] = limit
        self.tracks(scene, play, "Cells/%s/Sprite" % name, cels, props, True)
        scene.node(name, "Node2D", "Cells", [])
        scene.node("Sprite", "Sprite2D", "Cells/" + name, props)

    def battler_cell(self, scene: tscn.Scene, play: tscn.Animation, index: int, cels: list, script) -> None:
        """The user's (0) or the target's (1) own sprite: a cel only when the animation changes it."""
        point = USER_POINT if index == 0 else TARGET_POINT
        still = [point[0], point[1], 100, 0, 0, 0, 1]
        changed = False
        for cel in cels:
            if cel is None:
                continue
            if [at(cel, i) for i in range(7)] != still or at(cel, OPACITY, 255) != 255 or at(cel, ZOOM_Y, 100) != 100:
                changed = True
            if any(at(cel, i) for i in range(COLOR, TONE + 4)):
                changed = True
        if not changed:
            return
        name = "User" if index == 0 else "Target"
        props = [("script", script), ("role", index + 1)]
        self.tracks(scene, play, "Cells/%s/Sprite" % name, cels, props, False)
        scene.node(name, "Node2D", "Cells", [])
        scene.node("Sprite", "Sprite2D", "Cells/" + name, props)
