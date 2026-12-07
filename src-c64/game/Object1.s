
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Object1"
; B%=P%
; [OPT pass

InitObj:
  lda #$80
  sta ObjSt,X
  lda #0
  sta ObjPOff,X
  sta ObjDestr,X
  sta ObjDirCnt,X

InitObjB:
  tya
  sta ObjGTyp,X
  lda TGTypConv,Y
  sta ObjGra,X
  lda TSpWid,Y
  sta ObjWid,X
  lda TSpXWid,Y
  sta ObjXWid,X
  lda TSpHei,Y
  sta ObjHei,X
  lda TSpNFrm,Y
  sta ObjNumFrm,X
  sta ObjFrm,X
  lda TSpHits,Y
  sta ObjHits,X
  lda TSpInfo,Y
  sta ObjInfo,X
  rts

TSpWid:
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 4
  .byte 3
  .byte 2
  .byte 4
  .byte 4
  .byte 4
  .byte 4

TSpXWid:
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 7
  .byte 5
  .byte 3
  .byte 7
  .byte 7
  .byte 7
  .byte 7

TSpHei:
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 16
  .byte 7
  .byte 8
  .byte 8
  .byte 32
  .byte 32
  .byte 32
  .byte 32

TSpNFrm:
  .byte <(6-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(2-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(2-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)
  .byte <(1-1)

TSpHits:
  .byte 1
  .byte 1
  .byte 1
  .byte 1
  .byte 1
  .byte 1
  .byte 1
  .byte 1
  .byte 1
  .byte 2
  .byte 2
  .byte 2
  .byte 12
  .byte 1
  .byte 2
  .byte 1
  .byte 1
  .byte 1
  .byte 32
  .byte 32
  .byte 36
  .byte 36

TSpInfo:
  .byte 0
  .byte 0
  .byte $80
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte $82
  .byte 0
  .byte $48
  .byte $61
  .byte $61
  .byte 1
  .byte 6
  .byte 6
  .byte 6
  .byte 6

TGTypScore:
  .byte 0
  .byte 0
  .byte 0
  .byte 0
  .byte 6
  .byte 4
  .byte 5
  .byte 10
  .byte 8
  .byte 10
  .byte 12
  .byte 9
  .byte 20
  .byte 5
  .byte 20
  .byte 0
  .byte 0
  .byte 0
  .byte 150
  .byte 150
  .byte 200
  .byte 200

KillObj:
  ldy #0
  jsr InitObj
  lda #$81
  sta ObjSt,X
  rts

InitMe:
  ldx #0
  lda ShipInfo
  and #3
  tay
  iny
  jsr InitObj
  lda #XExcess+36
  sta ObjX+0
  lda #$E8+3
  sta ObjY+0
  ldx #0
  jmp ObjDraw   ; C64: show the ship (the BBC plotted it here); CalcSpInfo is not needed
