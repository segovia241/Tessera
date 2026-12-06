// Tera Blast (Scarlet / Violet): the user, lit by its Tera Jewel, fires the gathered light. B2W2
// has no Tera Blast: this script is made for Tessera from B2W2's own material, played by the same
// effect VM port: Power Gem's crystals gathering on the user (particles 587), Flash Cannon's ball
// of light and its flight (609, 610), and on the target Flash Cannon's double flash (610) with Power
// Gem's crystals breaking over it (587, its own hit), so the burst is of the same light crystals.

#include "asm/btlv_effvm.inc"

    ScriptHeader 1
    ScriptVariant TeraBlast

TeraBlast:
    PaletteFade 4, 0, 13, 2, 0
    McssSetValue EFFVM_ALL, 1
    CameraMovePreset 1, 9, 16, 0, 8
    McssPalFade EFFVM_ATTACKER, 0, 8, 6, 0x7fff
    SetYield FALSE
    PlaySE SEQ_SE_W278_01, 1, EFFVM_ATTACKER, 0, 0, 115, 0, 0, 0
    PlaySE SEQ_SE_DUMMY5, 1, EFFVM_ATTACKER, 80, 0, 0, 0, 0, 0
    MoveSE 1, 0, 0, 0, 3000, 0, 75, 0, 0
    PlaySE SEQ_SE_W179_03, 2, EFFVM_ATTACKER, 60, 0, 110, 0, 0, 0
    PlaySE SEQ_SE_W015_01, 3, EFFVM_ATTACKER, 120, -1000, 127, 0, 0, 0
    PanSE 3, 0, EFFVM_ATTACKER, EFFVM_DEFENDER, 70, 20, 0, 0
    SetYield TRUE
    ParticleLoad 587
    ParticleLoad 609
    ParticleLoad 610
    EmitterAdd 587, 2, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 30
    EmitterAdd 609, 0, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 609, 1, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 609, 2, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 610, 3, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 610, 2, EFFVM_EMIT_ATTACKER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    WaitFrames 90
    McssPalFade EFFVM_ATTACKER, 8, 0, 1, 0x7fff
    EmitterMove 610, 0, 1, EFFVM_EMIT_ATTACKER, EFFVM_EMIT_DEFENDER, 0x2000, 0x10000, 0, 0x99a, 0x1000, 0
    CameraMovePreset 1, 11, 16, 0, 8
    WaitFrames 16
    SetYield FALSE
    PlaySE SEQ_SE_W129_04, 2, EFFVM_DEFENDER, 0, 100, 90, 0, 0, 0
    PlaySE SEQ_SE_W121_01, 1, EFFVM_DEFENDER, 0, 0, 120, 0, 0, 0
    PlaySE SEQ_SE_W319_01, 3, EFFVM_DEFENDER, 20, 0, 127, 0, 0, 0
    SetYield TRUE
    PaletteFade 4, 13, 12, 2, 31710
    EmitterAdd 610, 1, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x99a, 0x1000
    EmitterAdd 587, 0, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    EmitterAdd 587, 3, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x1000, 0x1000
    McssSetVanish EFFVM_DEFENDER, TRUE
    WaitFrames 5
    EmitterAdd 610, 1, EFFVM_EMIT_DEFENDER, 8, 0x2000, 0, 0, 0x1000, 0x1000, 0x99a, 0x1000
    WaitFrames 30
    McssScale EFFVM_DEFENDER, 2, 0x333, -0x333, 2, 1, 7
    McssMoveXY EFFVM_DEFENDER, 2, 0x333, 0, 2, 0, 10
    Wait EFFVM_WAIT_ALL
    PaletteFade 4, 12, 0, 2, 31710
    CameraMovePreset 1, 8, 16, 0, 8
    McssSetValue EFFVM_ALL, 0
    McssSetVanish EFFVM_ALL, FALSE
    Wait EFFVM_WAIT_ALL
    End
