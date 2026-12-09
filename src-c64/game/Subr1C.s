
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Subr1C"
; B%=P%
; [OPT pass

ClrArrows:
  ldy #0
  jsr ClrArrowB
  ldy #1

ClrArrowB:
  jsr CalArrInf
  lda #0
ClAr0:
  sta (temp1),Y
  dey
  bpl ClAr0
  rts

EorArrow:
  ldy Player
EorArrowB:
  jsr CalArrInf
EoAr0:
  lda ArrowGra,X
  eor (temp1),Y
  sta (temp1),Y
  dex
  dey
  bpl EoAr0
  rts

PutArrow:
  ldy Player
  jsr CalArrInf
PuAr0:
  lda ArrowGra,X
  sta (temp1),Y
  dex
  dey
  bpl PuAr0
  rts

TArrwX:
  .byte 28
  .byte 48

CalArrInf:
  sty temp2
  ldx TArrwX,Y
  ldy #0
  jsr xycalc
  sta temp1+1
  stx temp1
  ldx #$F
  lda temp2
  beq ClArIn0
  ldx #$1F
ClArIn0:
  ldy #$F
  rts

TNegKey:
  .byte $C8
  .byte $AE
  .byte $00   ; C64: no K (keys and joystick both work); 0 is no key
  .byte $FE   ; P S - CTRL

OpKeys:
  ldx #2   ; Default key check, P S K (not 1/2 players)

OpKeysB:
  lda VSyncMast
  and #$F
  bne OpKeEx

  stx LoopB
OpKe0:
  ldy LoopB
  ldx TNegKey,Y
  jsr check_key
  bne OpKe1
  jsr ProcOp
OpKe1:
  dec LoopB
  bpl OpKe0
OpKeEx:
  rts

ProcOp:
  jsr PlotTog   ; Plot last letter then toggle flag & char
  lda LoopB
  cmp #2
  bcs NoFlh
  jsr flush   ; FX 15,0 clear all buffers
NoFlh:
  ldy LoopB
  bne PlotOpt   ; If not pause option

ProcO0:
  jsr chkp
  beq ProcO0   ; Wait until released
  jsr PlotOpt   ; Show P
ProcO1:
  jsr chkp
  bne ProcO1   ; Wait until pressed
ProcO2:
  jsr chkp
  beq ProcO2   ; Wait until released

PlotTog:
  jsr PlotOpt
  ldy LoopB
  lda TCurChr,Y
  eor TEorChr,Y
  sta TCurChr,Y
  lda FlagBase,Y
  eor #$80
  sta FlagBase,Y
  rts

PlotOpt:
  ldy LoopB
PlotOptB:
  lda TChrX,Y
  sta TxOptChr+0
  lda TChrY,Y
  sta TxOptChr+1
  lda TChrCol,Y
  sta TxOptChr+2
  lda TCurChr,Y
  sta TxOptChr+3
  ldy #16
  jmp pstring   ; Erase/Display option letter

TChrX:
  .byte 76
  .byte 74
  .byte 70
  .byte 71   ; P S K CTRL (C64: 1/2 moved from 68 into K's place, beside S)

TChrY:
  .byte <($F8+2)
  .byte <($F8+0)
  .byte <($F8+2)
  .byte <($F8+0)   ; P S K CTRL

TChrCol:
  .byte $08
  .byte $88
  .byte $08
  .byte $88   ; P S K CTRL

TCurChr:
  .byte <(' '-32)
  .byte <('S'-32)
  .byte <('K'-32)
  .byte <('1'-32)

FlagBase:
FPause:
  .byte $00   ; Default pause off
FSound:
  .byte $80   ; sound on
FKeyJoy:
  .byte $80   ; keyboard
FnumPlyr:
  .byte $00   ; 1 player

TEorChr:
  .byte <((' '-32) .bitxor ('P'-32))
  .byte <(('S'-32) .bitxor ('Q'-32))
  .byte <(('K'-32) .bitxor ('J'-32))
  .byte <(('1'-32) .bitxor ('2'-32))

; ]

; PRINT"Subr. 1C   from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%:RETURN
