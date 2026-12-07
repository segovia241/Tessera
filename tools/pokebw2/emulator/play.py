"""play.py STATE OUT FRAMES EVERY [PLAN] [--save NEWSTATE] [--top]: loads STATE, runs FRAMES frames pressing the
keys of PLAN ("A@10,A@70": key at frame, held 5 frames), saves OUT_<frame>.png every EVERY frames (the top screen
only with --top) and NEWSTATE at the end."""
import sys
from desmume.emulator import DeSmuME
from desmume.controls import Keys, keymask
import ds_clock
state, out, frames, every = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
rest = sys.argv[5:]
plan = {}
if rest and '@' in rest[0]:
    for item in rest[0].split(','):
        key, at = item.split('@')
        plan.setdefault(int(at), []).append(key)
save = rest[rest.index('--save') + 1] if '--save' in rest else None
top = '--top' in rest
emu = DeSmuME()
ds_clock.set_hour(emu)
emu.open(sys.argv[sys.argv.index('--rom') + 1] if '--rom' in sys.argv else 'test.nds')
emu.volume_set(0)
emu.savestate.load_file(state)
held = {}
for i in range(frames):
    for key in plan.get(i, []):
        emu.input.keypad_add_key(keymask(getattr(Keys, 'KEY_' + key)))
        held[key] = i + 5
    for key, until in list(held.items()):
        if i == until:
            emu.input.keypad_rm_key(keymask(getattr(Keys, 'KEY_' + key)))
            del held[key]
    emu.cycle(with_joystick=False)
    if every and i % every == every - 1:
        image = emu.screenshot()
        if top:
            image = image.crop((0, 0, 256, 192))
        image.save('%s_%05d.png' % (out, i + 1))
if save:
    emu.savestate.save_file(save)
emu.destroy()
