"""ds_clock.set_hour(emu): with DS_HOUR set in the environment (0-23), turns DeSmuME's clock to that hour of today
(`rtcHourOverride` adds whole hours to the computer's time), so B2W2 lights its battles and fields for it. Without
it the clock is the computer's."""
import ctypes
import datetime
import os


def set_hour(emu):
    wanted = os.environ.get('DS_HOUR', '')
    if wanted == '':
        return
    offset = (int(wanted) - datetime.datetime.now().hour) % 24
    ctypes.c_int.in_dll(emu.lib, 'rtcHourOverride').value = offset
    print('DS clock: hour', wanted, '(+%d h)' % offset)
