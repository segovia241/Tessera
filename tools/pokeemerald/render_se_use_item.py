"""Renders pokeemerald's SE_USE_ITEM (sound/songs/midi/se_use_item.s), the sound of a medicine
used on a Pokémon in the party menu (party_menu.c), to
addons/tessera_pokebw2/audio/se/emerald/use_item.ogg:

python3 tools/pokeemerald/render_se_use_item.py        (needs ffmpeg)

The song is one track on the Game Boy's first square channel (voicegroup rs_sfx_1): at 132 beats a
minute (24 ticks a beat), voice 91 plays C at tick 0 and tick 4 for 2 ticks each and voice 90 at
tick 8 for 15 ticks, all bent 6/64 of two semitones down. Both voices are a 50% square with the
channel's frequency sweep going up (voice 91: shift 5, voice 90: shift 7, a step every 1/128 s)
and an envelope that falls a level a frame to 9/15 of its peak and is cut when the note ends.
The square, its sweep and the envelope are computed here as the hardware does; the reverb the
song asks for (50) is not added.
"""
import struct
import subprocess
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "addons/tessera_pokebw2/audio/se/emerald/use_item.ogg"

RATE = 44100
OVERSAMPLE = 8
TICK = 60.0 / 132.0 / 24.0
KEY = 60
BEND = -6 / 64.0 * 2.0
VELOCITY = 112 / 127.0
NOTES = [(0, 2, 5), (4, 2, 5), (8, 15, 7)]
SUSTAIN = 9 / 15.0
PEAK = 15


def render() -> list:
    total = int((24 * TICK + 0.05) * RATE)
    out = [0.0] * total
    hertz = 440.0 * 2.0 ** ((KEY - 69 + BEND) / 12.0)
    for start_tick, length, shift in NOTES:
        register = int(round(2048 - 131072.0 / hertz))
        first = int(start_tick * TICK * RATE)
        count = int(length * TICK * RATE)
        phase = 0.0
        peak = round(PEAK * VELOCITY)
        floor = round(peak * SUSTAIN)
        for i in range(count):
            seconds = i / RATE
            steps = int(seconds * 128)
            value = register
            for _ in range(steps):
                value += value >> shift
            if value > 2047:
                break
            level = max(floor, peak - int(seconds * 60))
            step = 131072.0 / (2048 - value) / (RATE * OVERSAMPLE)
            acc = 0.0
            for _ in range(OVERSAMPLE):
                phase = (phase + step) % 1.0
                acc += 1.0 if phase < 0.5 else -1.0
            out[first + i] += acc / OVERSAMPLE * level / 15.0
    return out


def main() -> None:
    samples = render()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    raw = OUT.with_suffix(".wav")
    with wave.open(str(raw), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * 0.35)) * 32767)) for s in samples))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(raw), "-c:a", "libvorbis", "-q:a", "6", str(OUT)], check=True)
    raw.unlink()
    print("%s: %.2f s" % (OUT.name, len(samples) / RATE))


if __name__ == "__main__":
    main()
