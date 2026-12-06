// Max Wyrmwind, the Dragon-type Max Move (Sword / Shield). B2W2 has no Max Moves: this script is
// made for Tessera from B2W2's own material, played by the same effect VM port: Dragon Pulse's
// charge and blast (particles 585) and Twister's whirlwind (410) closing round the target, with
// the stage dimmed to the Max Moves' dark red.

#include "asm/btlv_effvm.inc"

    ScriptHeader 1
    ScriptVariant MaxWyrmwind

MaxWyrmwind:
    CameraMovePreset 1, 9, 16, 0, 12
    McssSetVanish EFFVM_ATTACKER, TRUE
    PaletteFade 4, 0, 14, 1, 0x0811
    McssPalFade EFFVM_ATTACKER, 0, 12, 2, 0x1f
    McssSetValue EFFVM_ALL, 1
    ParticleLoad 585
    ParticleLoad 410
    SetYield FALSE
    PlaySE SEQ_SE_W027_01, 1, EFFVM_ATTACKER, 0, 0, 110, 0, 0, 0
    PlaySE SEQ_SE_DUMMY5, 1, EFFVM_ATTACKER, 70, 0, 0, 0, 0, 0
    MoveSE 1, 0, 0, -2000, 2000, 0, 70, 0, 0
    PlaySE SEQ_SE_W307_01, 2, EFFVM_ATTACKER, 70, 2000, 110, 0, 0, 0
    PlaySE SEQ_SE_DUMMY5, 2, EFFVM_ATTACKER, 170, 0, 0, 0, 0, 0
    PlaySE SEQ_SE_W088_02, 3, EFFVM_DEFENDER, 100, 0, 127, 0, 0, 0
    PlaySE SEQ_SE_W088_02, 3, EFFVM_DEFENDER, 112, 0, 127, 0, 0, 0
    PlaySE SEQ_SE_W059_01, 0, EFFVM_DEFENDER, 120, 0, 110, 0, 0, 0
    PanSE 2, 0, EFFVM_ATTACKER, EFFVM_DEFENDER, 65, 40, 0, 0
    SetYield TRUE
    EmitterAdd 585, 1, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 585, 2, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 585, 3, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 60
    McssPalFade EFFVM_ATTACKER, 12, 0, 2, 0x1f
    CameraMovePreset 1, 11, 32, 0, 22
    EmitterAdd 585, 0, EFFVM_EMIT_ATTACKER, EFFVM_EMIT_DEFENDER, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 20
    EmitterAdd 410, 0, EFFVM_EMIT_DEFENDER, 8, 0x800, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 410, 1, EFFVM_EMIT_DEFENDER, 8, 0, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    McssSetVanish EFFVM_DEFENDER, TRUE
    McssMoveXY EFFVM_DEFENDER, 2, 0x4cd, 0, 1, 2, 14
    CameraShake 0, 0x333, 0, 2, 0, 8
    WaitFrames 30
    EmitterAdd 410, 0, EFFVM_EMIT_DEFENDER, 8, 0x800, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    Wait EFFVM_WAIT_ALL
    PaletteFade 4, 14, 0, 0, 0x0811
    McssSetValue EFFVM_ALL, 0
    McssSetVanish EFFVM_DEFENDER, FALSE
    McssSetVanish EFFVM_ATTACKER, FALSE
    CameraMovePreset 1, 8, 16, 0, 12
    Wait EFFVM_WAIT_ALL
    End
