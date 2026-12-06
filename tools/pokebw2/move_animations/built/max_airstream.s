// Max Airstream, the Flying-type Max Move (Sword / Shield). B2W2 has no Max Moves: this script is
// made for Tessera from B2W2's own material, played by the same effect VM port: Aeroblast's
// charge, stream and sky background (particles 348, background 78) and Air Slash's blades (582)
// cutting the target again and again, with the stage dimmed to the Max Moves' dark red.

#include "asm/btlv_effvm.inc"

    ScriptHeader 1
    ScriptVariant MaxAirstream

MaxAirstream:
    CameraMovePreset 1, 9, 16, 0, 12
    PaletteFade 4, 0, 14, 1, 0x0811
    McssPalFade EFFVM_ATTACKER, 0, 12, 2, 0x1f
    Wait EFFVM_WAIT_ALL
    SetYield FALSE
    PlaySE SEQ_SE_W027_01, 1, EFFVM_ATTACKER, 0, 0, 115, 0, 0, 0
    PlaySE SEQ_SE_DUMMY5, 1, EFFVM_ATTACKER, 55, 0, 0, 0, 0, 0
    MoveSE 1, 0, 0, -1000, 2000, 0, 50, 0, 0
    SetYield TRUE
    ParticleLoad 348
    EmitterAdd 348, 1, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 348, 2, EFFVM_EMIT_ATTACKER, EFFVM_EMIT_DEFENDER, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 40
    McssPalFade EFFVM_ATTACKER, 12, 0, 2, 0x1f
    CameraMovePreset 1, 11, 32, 0, 22
    SetYield FALSE
    PlaySE SEQ_SE_W055_01, 2, EFFVM_ATTACKER, 0, 0, 115, 0, 0, 0
    PlaySE SEQ_SE_DUMMY5, 2, EFFVM_ATTACKER, 80, 0, 0, 0, 0, 0
    PlaySE SEQ_SE_W307_01, 1, EFFVM_ATTACKER, 0, 0, 90, 0, 0, 0
    PlaySE SEQ_SE_DUMMY5, 1, EFFVM_ATTACKER, 80, 0, 0, 0, 0, 0
    PanSE 1, 0, EFFVM_ATTACKER, EFFVM_DEFENDER, 0, 40, 0, 0
    PanSE 2, 0, EFFVM_ATTACKER, EFFVM_DEFENDER, 0, 40, 0, 0
    SetYield TRUE
    LoadBg 78
    SetVanish 2, 0
    PaletteFade 3, 0, 16, 1, 0
    WaitFrames 8
    SetVanish 0, 1
    SetVanish 1, 1
    WaitFrames 2
    PaletteFade 3, 16, 0, 1, 0
    WaitFrames 4
    McssPalFade EFFVM_DEFENDER, 0, 12, 0, 0x7fff
    EmitterAdd 348, 0, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    ParticleLoad 582
    SetYield FALSE
    PlaySE SEQ_SE_W001_01, 0, EFFVM_DEFENDER, 0, 0, 127, 0, 0, 0
    PlaySE SEQ_SE_W002_01, 1, EFFVM_DEFENDER, 10, 0, 120, 0, 0, 0
    PlaySE SEQ_SE_W001_01, 0, EFFVM_DEFENDER, 20, 0, 127, 0, 0, 0
    PlaySE SEQ_SE_W002_01, 1, EFFVM_DEFENDER, 30, 300, 120, 0, 0, 0
    PlaySE SEQ_SE_W001_01, 0, EFFVM_DEFENDER, 40, 0, 127, 0, 0, 0
    PlaySE SEQ_SE_W010_01, 2, EFFVM_DEFENDER, 50, 0, 120, 0, 0, 0
    SetYield TRUE
    McssSetVanish EFFVM_DEFENDER, TRUE
    McssScale EFFVM_DEFENDER, 2, 0x4cd, -0x333, 2, 1, 8
    McssMoveXY EFFVM_DEFENDER, 2, 0x4cd, 0, 1, 2, 8
    CameraShake 0, 0x333, 0, 2, 0, 8
    EmitterAdd 582, 1, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 582, 2, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 14
    EmitterAdd 582, 3, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 14
    EmitterAdd 582, 1, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 582, 2, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 14
    EmitterAdd 582, 3, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 20
    McssPalFade EFFVM_DEFENDER, 12, 0, 0, 0x7fff
    PaletteFade 3, 0, 16, 1, 0
    Wait EFFVM_WAIT_ALL
    SetVanish 1, 0
    SetVanish 0, 0
    SetVanish 2, 1
    PaletteFade 4, 14, 0, 0, 0x0811
    McssSetVanish EFFVM_DEFENDER, FALSE
    CameraMovePreset 1, 8, 16, 0, 12
    Wait EFFVM_WAIT_ALL
    PaletteFade 3, 16, 0, 0, 0
    Wait EFFVM_WAIT_ALL
    End
