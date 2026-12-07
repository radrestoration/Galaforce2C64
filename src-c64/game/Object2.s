
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Object2"

InAllDead = $00
InInExh = $01
WtAllDead = $02
WtInExh = $03
InAlways = $80+4
CtrlFor = $80+5
CtrlNext = $80+6
CtrlGoto = $80+7
ChMaxAlID = $08
CtrlZonEnd = $09
InAlDeFlp = $0A
CtrlDummy = $0B
InAlwFeat = $80+$C
InExhFeat = $0D

; B%=P%
; [OPT pass

CallInd:
  jmp (temp1)

InitInit:
  lda ObjSt+0
  bpl InIn2
  lsr A
  bcs InIn2

  lda SectAddr
  sta temp5
  lda SectAddr+1
  sta temp5+1

InIn0:
  ldy SectOff
  lda (temp5),Y
  iny
  sta temp5+2
  and #$7F
  tax
  lda TInCommLo,X
  sta temp1
  lda TInCommHi,X
  sta temp1+1
  jsr CallInd   ; Jump to action address in 'temp1'

InIn1:
  bit temp5+2
  bmi InIn0   ; Continue interpretation

InIn2:
  rts

TInCommLo:
  .byte <InCom0
  .byte <InCom1
  .byte <InCom2
  .byte <InCom3
  .byte <InCom4
  .byte <InCom5
  .byte <InCom6
  .byte <InCom7
  .byte <InCom8
  .byte <InCom9
  .byte <InCom10
  .byte <InCom11
  .byte <InCom12
  .byte <InCom13

TInCommHi:
  .byte >InCom0
  .byte >InCom1
  .byte >InCom2
  .byte >InCom3
  .byte >InCom4
  .byte >InCom5
  .byte >InCom6
  .byte >InCom7
  .byte >InCom8
  .byte >InCom9
  .byte >InCom10
  .byte >InCom11
  .byte >InCom12
  .byte >InCom13

InCom0:
  lda ActAliens
  ora ActInits
  bne InCEx
  jmp InitInVarB

InCom1:
  lda ActInits
  bne InCEx
  jmp InitInVarB

InCom2:
  lda ActAliens
  ora ActInits
  bne InCEx
  sty SectOff
  rts

InCom3:
  lda ActInits
  bne InCEx
  sty SectOff
  rts

InCom4:
  jmp InitInVarB

InCom5:
  lda (temp5),Y
  iny
  sty SectOff
  sta VInFCnt
  sty VInFOff
  rts

InCom6:
  dec VInFCnt
  beq InC60
  lda VInFOff
  sta SectOff
  rts

InC60:
  sty SectOff
  rts

InCom7:
  lda (temp5),Y
  sta SectOff
  rts

InCom8:
  lda ActAliens
  ora ActInits
  bne InCEx
  lda (temp5),Y
  iny
  sty SectOff
  sta MaxAlID
  sta UptoID

InCEx:
  rts

InCom9:
  lda ActAliens
  ora ActInits
  bne InCEx
  jsr ShowFlags
  inc level
  jsr ShowFlags
  jsr InitLev
  lda SectAddr
  sta temp5
  lda SectAddr+1
  sta temp5+1
  rts

InCom10:
  lda ActAliens
  ora ActInits
  bne InCEx
  lda (temp5),Y
  iny
  sty SectOff
  pha
  jsr InitInVar
  pla
  eor #$80   ; Toggle reverse flag bit
  jmp InitInVar

InCom11:
  rts

InCom13:
  lda ActInits
  bne InCEx

InCom12:
  jsr InitInVarB
  ldy SectOff
  bcs InCom12F   ; Allocation fail!
  lda (temp5),Y
  sta InitFeat,X
  lda #AlGraBase+10
  sta InitGTyp,X
  lda #1
  sta InitNum,X
InCom12F:
  iny
  sty SectOff
  rts

InitInVarB:
  lda (temp5),Y
  iny
  sty SectOff

InitInVar:
  tay
  ldx #MaxInit-1
InInVa2:
  lda InitSt,X
  bpl InInVa3
  dex
  bpl InInVa2
  sec
  rts   ; Failed to allocate to 'Init' var. C=1

InInVa3:
  inc ActInits
  lda #$80
  sta InitSt,X
  tya
  sta temp2
  sta InitPFlip,X
  and #$7F
  tay
  lda TPatInLo,Y
  sta temp1
  lda TPatInHi,Y
  sta temp1+1
  ldy #0
  lda (temp1),Y
  sta InitPat,X
  iny
  lda (temp1),Y
  cmp #$F0
  bcs InInVa0   ; If an X coordinate ctrl value, don't 'flip' it
  bit temp2
  bpl InInVa0
  sta temp2+1
  lda #XKill
  sec
  sbc temp2+1

InInVa0:
  sta InitX,X
  iny
  lda (temp1),Y
  sta InitY,X
  iny
  lda (temp1),Y
  bit temp2
  bpl InInVa1
  eor #$FF
  clc
  adc #1

InInVa1:
  sta InitRelX,X
  iny
  lda (temp1),Y
  sta InitRelY,X
  iny
  lda (temp1),Y
  clc
  adc #AlGraBase
  sta InitGTyp,X
  iny
  lda (temp1),Y
  sta InitNum,X
  iny
  lda (temp1),Y
  sta InitDelay,X
  sta InitRDelay,X
  clc

PrIni6:
  rts

ProcessInit:
  lda ObjSt+0
  bpl PrIni6   ; I'm dead/exploding
  lsr A
  bcs PrIni6   ; RTS in both cases

  ldx #MaxInit-1
PrIni0:
  lda InitSt,X
  bpl PrIni1
  lda InitDelay,X
  beq PrIni2
  dec InitDelay,X
PrIni1:
  dex
  bpl PrIni0
  rts

PrIni2:
  lda InitRDelay,X
  sta InitDelay,X
  ldy MaxAlID
PrIni3:
  lda ObjSt,Y
  bpl PrIni4
  dey
  bne PrIni3
  beq PrIni1   ; Always

PrIni4:
  dec InitNum,X
  bne PrIni5
  lda #0
  sta InitSt,X
  dec ActInits

PrIni5:
  inc ActAliens
  stx LoopA
  sty LoopB   ; Save IDs and juggle them about
  ldy InitGTyp,X
  ldx LoopB
  jsr InitObj
  ldx LoopA
  ldy LoopB
  lda InitFeat,X
  sta ObjFeat,Y
  lda InitX,X
  sta ObjX,Y
  clc
  adc InitRelX,X
  sta InitX,X
  lda InitY,X
  sta ObjY,Y
  clc
  adc InitRelY,X
  sta InitY,X
  lda InitPat,X
  sta ObjPat,Y
  lda InitPFlip,X
  sta ObjPFlip,Y

  lda ObjX,Y
  cmp #$F0
  bcc PrIni8   ; If not a ctrl 'X' value
  jsr rand
  and #$1F
  ldx ObjPFlip,Y
  bmi PrIni9
  clc
  adc #WindMinX
  jmp PrIni10

PrIni9:
  sta temp1
  lda #WindMaxX
  sec
  sbc temp1

PrIni10:
  sta ObjX,Y

PrIni8:
  lda ObjPFlip,Y
  bpl PrIni7
  lda ObjX,Y
  sec
  sbc ObjXWid,Y   ; Do additional X adjustment for reverse pat
  sta ObjX,Y   ; now that 'XWid' and final 'X' are known

PrIni7:
  ldx LoopB
  jsr ObjDraw   ; C64: show the new object (the BBC plotted it here)
  ldx LoopA
  jmp PrIni1

; ]

; PRINT"Object 2   from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
