// G-Max Wildfire, Gigantamax Charizard's Max Move (Sword / Shield). B2W2 has no Max Moves: this
// script is made for Tessera from B2W2's own material, played by the same effect VM port:
// Overheat's charge (particles 490, background 123), Fire Blast's star (295) and its burning
// background (60), and Eruption's falling fire (455) over the target, with the stage dimmed to
// the Max Moves' dark red.

#include "asm/btlv_effvm.inc"

    ScriptHeader 1
    ScriptVariant GmaxWildfire

GmaxWildfire:
    CameraMovePreset 1, 9, 16, 0, 8
    PaletteFade 4, 0, 14, 1, 0x0811
    McssPalFade EFFVM_ATTACKER, 0, 12, 2, 0x1f
    SetYield FALSE
    PlaySE SEQ_SE_W157_03, 3, EFFVM_ATTACKER, 0, 0, 120, 0, 0, 0
    PlaySE SEQ_SE_DUMMY5, 3, EFFVM_ATTACKER, 70, 0, 0, 0, 0, 0
    MoveSE 3, 0, 0, 0, 3000, 0, 50, 0, 0
    SetYield TRUE
    ParticleLoad 490
    McssSetVanish EFFVM_ATTACKER, TRUE
    McssMoveXY EFFVM_ATTACKER, 2, 0x333, 0, 2, 1, 6
    EmitterAdd 490, 0, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 490, 1, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    Wait EFFVM_WAIT_ALL
    McssSetVanish EFFVM_ATTACKER, FALSE
    McssPalFade EFFVM_ATTACKER, 12, 0, 2, 0x1f
    ParticleLoad 295
    CameraMovePreset 1, 11, 32, 0, 28
    EmitterAdd 295, 7, EFFVM_EMIT_ATTACKER, EFFVM_EMIT_DEFENDER, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    SetYield FALSE
    PlaySE SEQ_SE_W307_01, 1, EFFVM_ATTACKER, 0, 0, 127, 0, 0, 0
    PanSE 1, 0, EFFVM_ATTACKER, EFFVM_DEFENDER, 0, 60, 0, 0
    SetYield TRUE
    Wait EFFVM_WAIT_ALL
    SetYield FALSE
    PlaySE SEQ_SE_W121_01, 1, EFFVM_DEFENDER, 0, 0, 120, 0, 0, 0
    PlaySE SEQ_SE_W121_01, 0, EFFVM_DEFENDER, 10, 0, 120, 0, 0, 0
    PlaySE SEQ_SE_W306_01, 2, EFFVM_DEFENDER, 20, -500, 110, 0, 0, 0
    PlaySE SEQ_SE_W121_01, 0, EFFVM_DEFENDER, 45, -400, 120, 0, 0, 0
    PlaySE SEQ_SE_W121_01, 1, EFFVM_DEFENDER, 70, -400, 127, 0, 0, 0
    SetYield TRUE
    LoadBg 60
    SetVanish 1, 1
    SetVanish 0, 1
    SetVanish 2, 0
    BgMove 2, 0, 8, 2, 0, 16
    EmitterAdd 295, 0, EFFVM_EMIT_DEFENDER, 8, 0x3000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 295, 1, EFFVM_EMIT_DEFENDER, 8, 0x3000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 295, 2, EFFVM_EMIT_DEFENDER, 8, 0x3000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 295, 3, EFFVM_EMIT_DEFENDER, 8, 0x3000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 295, 4, EFFVM_EMIT_DEFENDER, 8, 0x3000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 295, 5, EFFVM_EMIT_DEFENDER, 8, 0x3000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    McssPalFade EFFVM_DEFENDER, 0, 10, 2, 0x1f
    McssSetVanish EFFVM_DEFENDER, TRUE
    McssScale EFFVM_DEFENDER, 2, -0x333, 0x4cd, 2, 1, 6
    CameraShake 0, 0x4cd, 0, 2, 0, 10
    ParticleLoad 455
    WaitFrames 20
    EmitterAdd 455, 1, EFFVM_EMIT_DEFENDER, 8, 0x4cd, 0, 0, 0x1000, 0x1000, 0x99a, 0x1000
    WaitFrames 15
    EmitterAdd 455, 4, EFFVM_EMIT_DEFENDER, 8, 0xb33, 0, 0, 0x1000, 0x1000, 0xccd, 0x1000
    WaitFrames 15
    EmitterAdd 455, 2, EFFVM_EMIT_DEFENDER, 8, 0x4cd, 0, 0, 0x1000, 0x1000, 0x99a, 0x1000
    WaitFrames 15
    EmitterAdd 455, 3, EFFVM_EMIT_DEFENDER, 8, 0xb33, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 40
    McssPalFade EFFVM_DEFENDER, 10, 0, 2, 0x1f
    PaletteFade 3, 0, 16, 0, 0
    WaitFrames 10
    SetVanish 1, 0
    SetVanish 0, 0
    SetVanish 2, 1
    McssSetVanish EFFVM_DEFENDER, FALSE
    CameraMovePreset 1, 8, 16, 0, 8
    PaletteFade 4, 14, 0, 1, 0x0811
    Wait EFFVM_WAIT_ALL
    PaletteFade 3, 16, 0, 0, 0
    Wait EFFVM_WAIT_ALL
    End
