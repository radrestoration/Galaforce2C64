; Galaforce 2 C64 - the game: Kevin Edwards' BBC source (translated by tools/bbc2ca65.py, then edited: see NOTES.md) and the
; C64 side (hal.s: keys, joystick, start-up; sprite.s: the display).
.setcpu "6502"
.repeat 256, I   ; plain ASCII for character constants: the -t c64 default maps them to PETSCII
  .charmap I, I
.endrepeat
.export entry

.include "game/CONST.s"
.include "game/ZpWork.s"
.segment "BSS"
.include "game/AbsWork.s"

.segment "CODE"
entry:
    jmp c64start
.include "game/Main.s"
.include "game/MainB.s"
.include "game/Rout1.s"
.include "game/Rout2.s"
.include "game/High.s"
.include "game/SUBR1.s"
.include "game/Subr1B.s"
.include "game/Subr1C.s"
.include "game/Subr2.s"
.include "game/Flags.s"
.include "game/ObjPro.s"
.include "game/ObjPro2.s"
.include "game/Object1.s"
.include "game/Object2.s"
.include "game/Object3.s"
.segment "DATA"   ; pure data, in the VIC bank behind the shapes (room is short below $4000)
.include "game/PatIn1.s"
.include "game/PatDat1.s"
.include "game/PatDat2.s"
.include "game/PatDat3.s"
.include "game/Sect1.s"
.include "game/Sect2.s"
.include "game/Vectors1.s"
.include "game/Vectors2.s"
.segment "CODE"
.include "game/MODULE.s"
.segment "DATA"
.include "game/DataFiles.s"
.segment "CODE"
.include "hal.s"
.include "effects.s"
.include "sound.s"
.include "sprite.s"
; PAL / NTSC detection and the 50 Hz tick: rad-tools c64/timing.s, with the game's own zero-page variables
C64_TIMING_VARS = 1
c64_ntsc = sz_ntsc
c64_ncnt = sz_ncnt
.include "timing.s"
