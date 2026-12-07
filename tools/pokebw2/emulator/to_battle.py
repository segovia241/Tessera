"""to_battle.py ROM STATE: new game pressing A until the patched opening scene starts the battle, then waits
for the command menu and saves STATE there (with STATE.png)."""
import sys
from desmume.emulator import DeSmuME
from desmume.controls import Keys, keymask
import ds_clock
rom, state = sys.argv[1], sys.argv[2]
mash_until = int(sys.argv[3]) if len(sys.argv) > 3 else 8600
total = int(sys.argv[4]) if len(sys.argv) > 4 else 10200
emu = DeSmuME()
ds_clock.set_hour(emu)
emu.open(rom)
emu.volume_set(0)
for i in range(total):
    if 700 <= i < mash_until:
        if i % 60 == 0:
            emu.input.keypad_add_key(keymask(Keys.KEY_A))
        elif i % 60 == 5:
            emu.input.keypad_rm_key(keymask(Keys.KEY_A))
    emu.cycle(with_joystick=False)
emu.screenshot().save(state + '.png')
emu.savestate.save_file(state)
emu.destroy()
