
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.ObjPro2"
; B%=P%
; [OPT pass

; 'MoveObject' processes the movement of an object using its pattern
; data, or in the case of my ship, the contents of 'XIndex' and 'YIndex'
; are used.

; On Entry 'CurrId' = Valid ID of object being moved

MoveObject:
  ldx CurrId
  bne MvObj0   ; If not my ID

  lda ObjSt+0
  lsr A
  bcs MvObj2   ; Don't move me if I'm exploding

  lda ShipInfo
  and #3
  clc
  adc #1
  cmp ObjGTyp+0
  beq MveNewG   ; No graphic change
  tay
  ldx #0
  jsr InitObj

MveNewG:
  lda ObjX+0
  clc
  adc XIndex
  cmp #WindMinX
  bcc FlpDemDir
  cmp #WindMaxX-6
  bcs FlpDemDir
  sta ObjX+0
  jmp MvObj1

FlpDemDir:
  lda DemoDir
  eor #$80
  sta DemoDir   ; Done even if not in demo mode

MvObj1:
  lda ObjY+0
  clc
  adc YIndex
  cmp #$98
  bcc MvObj2
  cmp #$F0
  bcs MvObj2
  sta ObjY+0
MvObj2:
  rts

MvObj0:
  lda ObjSt,X
  lsr A
  bcs MvObj2   ; RTS, Don't move an exploding object
  lda ObjDirCnt,X
  bne MvObj3
MvObj7:
  lda ObjSt,X
  lsr A
  bcs MvObj2   ; RTS if it has been killed
  ldy ObjPat,X
  lda TPatDatLo,Y
  sta temp1
  lda TPatDatHi,Y
  sta temp1+1
  ldy ObjPOff,X
  lda (temp1),Y
  sta ObjDirCnt,X
  iny
  lda (temp1),Y
  sta ObjRelY,X   ; Temp hold of Packed RelX/Y! OR Param
  iny
  tya
  sta ObjPOff,X

  lda ObjDirCnt,X
  bpl MvObj5
  and #$7F
  tay
  lda TPatComLo,Y
  sta temp2
  lda TPatComHi,Y
  sta temp2+1
  jmp (temp2)

MvObj5:
  lda ObjRelY,X
  and #$F
  ldy ObjPFlip,X
  bpl MvObj6
  eor #8
MvObj6:
  tay
  lda TRelXCon,Y
  sta ObjRelX,X
  lda ObjRelY,X
  lsr A
  lsr A
  lsr A
  lsr A
  tay
  lda TRelYCon,Y
  sta ObjRelY,X

MvObj3:
  dec ObjDirCnt,X
  lda ObjX,X
  clc
  adc ObjRelX,X
  cmp #XKill
  bcc MvObj4
  jmp KillObj   ; Explode object and RTS

MvObj4:
  sta ObjX,X
  lda ObjY,X
  clc
  adc ObjRelY,X
  sta ObjY,X
  rts

TRelXCon:
  .byte 0
  .byte <(+1)
  .byte <(+2)
  .byte <(+3)
  .byte <(+4)
  .byte <(+5)
  .byte <(+6)
  .byte <(+7)
  .byte 0
  .byte <(-1)
  .byte <(-2)
  .byte <(-3)
  .byte <(-4)
  .byte <(-5)
  .byte <(-6)
  .byte <(-7)

TRelYCon:
  .byte 0
  .byte <(+2)
  .byte <(+4)
  .byte <(+6)
  .byte <(+8)
  .byte <(+10)
  .byte <(+12)
  .byte <(+14)
  .byte 0
  .byte <(-2)
  .byte <(-4)
  .byte <(-6)
  .byte <(-8)
  .byte <(-10)
  .byte <(-12)
  .byte <(-14)

TPatComLo:
  .byte <MvNewInd
  .byte <MvFor
  .byte <MvNext
  .byte <MvDie
  .byte <MvInAl
  .byte <MvRndPat
  .byte <MvBotSeg
  .byte <MvNewGra
  .byte <MvHomeIn
  .byte <MvRndInAl
  .byte <MvNewPat
  .byte <MvTopSeg

TPatComHi:
  .byte >MvNewInd
  .byte >MvFor
  .byte >MvNext
  .byte >MvDie
  .byte >MvInAl
  .byte >MvRndPat
  .byte >MvBotSeg
  .byte >MvNewGra
  .byte >MvHomeIn
  .byte >MvRndInAl
  .byte >MvNewPat
  .byte >MvTopSeg

MvNewInd:
  lda ObjRelY,X
  sta ObjPOff,X
  jmp MvObj7

MvFor:
  lda ObjRelY,X
  sta ObjFCnt,X
  lda ObjPOff,X
  sta ObjFOff,X
  jmp MvObj7

MvNext:
  dec ObjFCnt,X
  beq MvNex0
  lda ObjFOff,X
  sta ObjPOff,X
  jmp MvObj7

MvNex0:
  dec ObjPOff,X
  jmp MvObj7

MvDie:
  jsr KillObj
  jmp MvObj7

MvRndInAl:
  jsr rand
  and #7
  bne MvInA2

MvInAl:
  lda ObjSt+0
  bpl MvInA2   ; No alien init if I'm dead or exploding
  lsr A
  bcs MvInA2

  ldy MaxAlID
MvInA0:
  lda ObjSt,Y
  bpl MvInA1
  dey
  bne MvInA0

MvInA2:
  inc ObjPOff,X   ; Make sure pointer skips over the two param bytes
  jmp MvObj7

MvInA1:
  lda NewAlID
  bne MvInA2   ; No new init if another is waiting to be init
; shouldn't occur, but just in case!
  inc ActAliens
  sty NewAlID   ; Save new alien ID 'flag' for plotting in 'ObjPro'
  lda ObjX,X
  sta ObjX,Y
  lda ObjY,X
  sta ObjY,Y
  lda ObjPFlip,X
  sta ObjPFlip,Y
  lda ObjRelY,X
  sta ObjPat,Y   ; 1st param is new alien's pattern

  ldy ObjPOff,X
  inc ObjPOff,X   ; Adjust for param byte 2
  lda (temp1),Y
  clc
  adc #AlGraBase
  tay   ; 2nd param is graphic type of alien
  ldx NewAlID
  jsr InitObj   ; Set up variables for new object
  lda ObjY,X
  clc
  adc ObjHei,X
  sta ObjY,X
  lda ObjXWid,X
  lsr A
  clc
  adc ObjX,X
  sta ObjX,X
  ldx CurrId
  jmp MvObj7   ; Restore ID of object originally being processed

MvRndPat:
  jsr rand
  bmi MvRnP0   ; 50/50 chance of new pattern being taken
MvNewPat:
  lda ObjRelY,X
  sta ObjPat,X
  lda #0
  sta ObjPOff,X

MvRnP0:
  jmp MvObj7

MvBotSeg:
  lda ObjY,X
  cmp #$D8
  bcs MvBot0
  lda ObjRelY,X
  sta ObjPOff,X
MvBot0:
  jmp MvObj7

MvNewGra:
  lda ObjPOff,X
  pha   ; InitObj 0s pattern offset, so must be saved
  lda ObjRelY,X
  clc
  adc #AlGraBase
  tay
  jsr InitObj
  pla
  sta ObjPOff,X
  jmp MvObj7

MvHomeIn:
  lda ObjX,X
  cmp ObjX+0
  bcc MvHo0
  lda #$80
  bmi MvHo1
MvHo0:
  lda #0
MvHo1:
  sta ObjPFlip,X
  dec ObjPOff,X
  jmp MvObj7

MvTopSeg:
  lda ObjY,X
  cmp #$40
  bcc MvTop0
  lda ObjRelY,X
  sta ObjPOff,X
MvTop0:
  jmp MvObj7

; ]

; PRINT"Obj.Pro. 2 from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
