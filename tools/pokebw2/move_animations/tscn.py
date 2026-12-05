"""Writes Godot 4 text scenes (.tscn) whose AnimationPlayer holds a move animation, so that the
result is a native, editable scene: tracks and keys are the ones the editor shows."""
import json
from pathlib import Path


class Raw:
    """A value already written in Godot's text format (Vector2(...), ExtResource("1")...)."""

    def __init__(self, text: str) -> None:
        self.text = text


class Name:
    """A StringName."""

    def __init__(self, text: str) -> None:
        self.text = text


def number(value: float) -> str:
    text = format(float(value), ".6g")
    return text if text not in ("-0", "") else "0"


def vec2(x: float, y: float) -> Raw:
    return Raw("Vector2(%s, %s)" % (number(x), number(y)))


def vec3(x: float, y: float, z: float) -> Raw:
    return Raw("Vector3(%s, %s, %s)" % (number(x), number(y), number(z)))


def vec4(x: float, y: float, z: float, w: float) -> Raw:
    return Raw("Vector4(%s, %s, %s, %s)" % (number(x), number(y), number(z), number(w)))


def color(r: float, g: float, b: float, a: float = 1.0) -> Raw:
    return Raw("Color(%s, %s, %s, %s)" % (number(r), number(g), number(b), number(a)))


def gd(value) -> str:
    if isinstance(value, Raw):
        return value.text
    if isinstance(value, Name):
        return "&" + json.dumps(value.text, ensure_ascii=False)
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return number(value)
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False)
    if isinstance(value, (list, tuple)):
        return "[" + ", ".join(gd(item) for item in value) + "]"
    if value is None:
        return "null"
    raise TypeError("cannot write %r" % (value,))


## Seconds between two calls of a method track that happen at the same time.
SAME_TIME_STEP = 0.001


class Track:
    def __init__(self, kind: str, path: str, discrete: bool = True) -> None:
        self.kind = kind
        self.path = path
        self.discrete = discrete
        self.keys = []

    def call(self, time: float, method: str, *args) -> None:
        self.keys.append((time, (method, list(args))))

    def key(self, time: float, value) -> None:
        if self.keys and self.keys[-1][0] == time:
            self.keys[-1] = (time, value)
        elif not self.keys or gd(self.keys[-1][1]) != gd(value):
            self.keys.append((time, value))

    def text(self, index: int) -> str:
        keys = sorted(self.keys, key=lambda item: item[0])
        if self.kind == "method":
            # Godot keeps one key for each time of a track: calls made at the same time are
            # spaced by SAME_TIME_STEP, in their order, so none is lost.
            spaced = []
            for time, value in keys:
                if spaced and time <= spaced[-1][0]:
                    time = round(spaced[-1][0] + SAME_TIME_STEP, 4)
                spaced.append((time, value))
            keys = spaced
        prefix = "tracks/%d/" % index
        lines = [prefix + 'type = "%s"' % self.kind, prefix + "imported = false", prefix + "enabled = true",
                 prefix + 'path = NodePath("%s")' % self.path, prefix + "interp = 1", prefix + "loop_wrap = true"]
        times = ", ".join(number(time) for time, _ in keys)
        ones = ", ".join("1" for _ in keys)
        if self.kind == "method":
            values = ", ".join('{\n"args": %s,\n"method": %s\n}' % (gd(args), gd(Name(method))) for _, (method, args) in keys)
            lines.append(prefix + 'keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"values": [%s]\n}' % (times, ones, values))
        else:
            values = ", ".join(gd(value) for _, value in keys)
            lines.append(prefix + 'keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": %d,\n"values": [%s]\n}' % (times, ones, 1 if self.discrete else 0, values))
        return "\n".join(lines)


class Animation:
    def __init__(self, name: str, length: float, step: float) -> None:
        self.name = name
        self.length = length
        self.step = step
        self.tracks = []

    def track(self, kind: str, path: str, discrete: bool = True) -> Track:
        track = Track(kind, path, discrete)
        self.tracks.append(track)
        return track


class Scene:
    """A scene: external resources, sub resources, nodes and the animations of its AnimationPlayer."""

    def __init__(self, root_name: str, root_type: str) -> None:
        self.root_name = root_name
        self.root_type = root_type
        self.ext = []
        self.subs = []
        self.root_props = []
        self.nodes = []
        self.animations = []

    def ext_resource(self, kind: str, path: str) -> Raw:
        for index, entry in enumerate(self.ext):
            if entry == (kind, path):
                return Raw('ExtResource("%d")' % (index + 1))
        self.ext.append((kind, path))
        return Raw('ExtResource("%d")' % len(self.ext))

    def sub_resource(self, kind: str, props: list) -> Raw:
        ident = "%s_%d" % (kind, len(self.subs) + 1)
        self.subs.append((kind, ident, props))
        return Raw('SubResource("%s")' % ident)

    def node(self, name: str, kind: str, parent: str, props: list) -> None:
        self.nodes.append((name, kind, parent, props))

    def text(self) -> str:
        out = []
        steps = len(self.ext) + len(self.subs) + len(self.animations) + 2
        out.append("[gd_scene load_steps=%d format=3]\n" % steps)
        for index, (kind, path) in enumerate(self.ext):
            out.append('[ext_resource type="%s" path="%s" id="%d"]' % (kind, path, index + 1))
        out.append("")
        for kind, ident, props in self.subs:
            out.append('[sub_resource type="%s" id="%s"]' % (kind, ident))
            out.extend("%s = %s" % (key, gd(value)) for key, value in props)
            out.append("")
        for index, animation in enumerate(self.animations):
            out.append('[sub_resource type="Animation" id="anim_%d"]' % index)
            out.append("resource_name = %s" % gd(animation.name))
            out.append("length = %s" % number(animation.length))
            out.append("step = %s" % number(animation.step))
            out.extend(track.text(i) for i, track in enumerate(animation.tracks))
            out.append("")
        out.append('[sub_resource type="AnimationLibrary" id="library"]')
        out.append("_data = {\n%s\n}\n" % ",\n".join('%s: SubResource("anim_%d")' % (gd(Name(a.name)), i) for i, a in enumerate(self.animations)))
        out.append('[node name="%s" type="%s"]' % (self.root_name, self.root_type))
        out.extend("%s = %s" % (key, gd(value)) for key, value in self.root_props)
        out.append("")
        for name, kind, parent, props in self.nodes:
            out.append('[node name="%s" type="%s" parent="%s"]' % (name, kind, parent))
            out.extend("%s = %s" % (key, gd(value)) for key, value in props)
            out.append("")
        out.append('[node name="AnimationPlayer" type="AnimationPlayer" parent="."]')
        out.append('libraries = {\n&"": SubResource("library")\n}\n')
        return "\n".join(out)


def write_scene(path: Path, scene: Scene, force: bool) -> bool:
    """Scenes are kept when they exist (they may have been edited by hand) unless `force`."""
    if path.exists() and not force:
        return False
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(scene.text(), encoding="utf-8")
    return True
