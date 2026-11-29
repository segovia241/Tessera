#include "asm/btlv_effvm.inc"

    ScriptHeader 1
    ScriptVariant Thunderbolt

Thunderbolt:
    McssSetMode EFFVM_ALL, 1
    McssSetValue EFFVM_ALL, 1
    WaitFrames 20
    CameraMove 2, 0, 0, 0, 0, 0, 0, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, -24547, 0, 15440, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, 53090, 0, -20560, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, -25326, -22660, 13428, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, -21669, 0, 13630, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, 46866, 0, -18151, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, -20331, -16961, 17085, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, -17317, 0, 10892, 2, 0, 0
    WaitFrames 28
    SetVanish 1, 1
    WaitFrames 16
    SetVanish 1, 0
    CameraMove 2, 0, 0, 0, 9234, 39621, -31764, 2, 0, 0
    WaitFrames 10
    McssSetMode EFFVM_ALL, 0
    McssSetValue EFFVM_ALL, 0
    End
    .balign 4
