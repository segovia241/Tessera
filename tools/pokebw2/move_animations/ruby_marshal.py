"""A small reader of Ruby's Marshal 4.8 format, enough for RPG Maker XP / Pokémon Essentials data
(PkmnAnimations.rxdata): no dependencies."""
import struct


class RubyObject:
    """An object, a user class wrapping a built-in value (`value`) or user-defined bytes (`data`)."""

    def __init__(self, class_name: str) -> None:
        self.class_name = class_name
        self.ivars = {}
        self.value = None
        self.data = b""

    def get(self, name: str, default=None):
        return self.ivars.get("@" + name, default)


class Reader:
    def __init__(self, data: bytes) -> None:
        self.data = data
        self.at = 0
        self.symbols = []
        self.objects = []
        if data[:2] != b"\x04\x08":
            raise ValueError("not a Ruby Marshal 4.8 file")
        self.at = 2

    def byte(self) -> int:
        self.at += 1
        return self.data[self.at - 1]

    def take(self, count: int) -> bytes:
        self.at += count
        return self.data[self.at - count:self.at]

    def fixnum(self) -> int:
        first = struct.unpack("b", self.take(1))[0]
        if first == 0:
            return 0
        if 5 <= first:
            return first - 5
        if first <= -5:
            return first + 5
        if first > 0:
            return int.from_bytes(self.take(first), "little")
        return int.from_bytes(self.take(-first), "little") - (1 << (8 * -first))

    def symbol(self) -> str:
        kind = self.byte()
        if kind == ord(":"):
            self.symbols.append(self.take(self.fixnum()).decode("utf-8", "replace"))
            return self.symbols[-1]
        if kind == ord(";"):
            return self.symbols[self.fixnum()]
        raise ValueError("expected a symbol at %d" % self.at)

    def keep(self, value):
        self.objects.append(value)
        return value

    def read(self):
        kind = chr(self.byte())
        if kind == "0":
            return None
        if kind == "T":
            return True
        if kind == "F":
            return False
        if kind == "i":
            return self.fixnum()
        if kind == ":":
            self.at -= 1
            return self.symbol()
        if kind == ";":
            self.at -= 1
            return self.symbol()
        if kind == "@":
            return self.objects[self.fixnum()]
        if kind == "I":
            value = self.read()
            for _ in range(self.fixnum()):
                key = self.symbol()
                item = self.read()
                if isinstance(value, RubyObject):
                    value.ivars[key] = item
            return value
        if kind == '"':
            raw = self.take(self.fixnum())
            return self.keep(raw.decode("utf-8", "replace"))
        if kind == "f":
            text = self.take(self.fixnum()).decode("ascii")
            return self.keep(float(text.split("\0")[0]) if text not in ("inf", "-inf", "nan") else float(text))
        if kind == "l":
            sign = self.byte()
            value = int.from_bytes(self.take(self.fixnum() * 2), "little")
            return self.keep(-value if sign == ord("-") else value)
        if kind == "[":
            out = self.keep([])
            for _ in range(self.fixnum()):
                out.append(self.read())
            return out
        if kind in "{}":
            out = self.keep({})
            for _ in range(self.fixnum()):
                key = self.read()
                out[key if not isinstance(key, (list, dict)) else id(key)] = self.read()
            if kind == "}":
                self.read()
            return out
        if kind == "o":
            out = self.keep(RubyObject(self.symbol()))
            for _ in range(self.fixnum()):
                key = self.symbol()
                out.ivars[key] = self.read()
            return out
        if kind == "C":
            index = len(self.objects)
            out = RubyObject(self.symbol())
            out.value = self.read()
            if index < len(self.objects):
                self.objects[index] = out
            else:
                self.objects.append(out)
            return out
        if kind == "u":
            out = self.keep(RubyObject(self.symbol()))
            out.data = self.take(self.fixnum())
            return out
        if kind == "U":
            out = self.keep(RubyObject(self.symbol()))
            out.value = self.read()
            return out
        if kind == "e":
            self.symbol()
            return self.read()
        if kind == "S":
            out = self.keep(RubyObject(self.symbol()))
            for _ in range(self.fixnum()):
                key = self.symbol()
                out.ivars["@" + key] = self.read()
            return out
        if kind in "cmM":
            return self.keep(self.take(self.fixnum()).decode("utf-8", "replace"))
        raise ValueError("unknown Marshal type %r at %d" % (kind, self.at - 1))


def load(path) -> object:
    with open(path, "rb") as file:
        return Reader(file.read()).read()


def color(value) -> tuple:
    """A Color or Tone dumped as four doubles."""
    if isinstance(value, RubyObject) and len(value.data) == 32:
        return struct.unpack("<4d", value.data)
    return (255.0, 255.0, 255.0, 255.0)
