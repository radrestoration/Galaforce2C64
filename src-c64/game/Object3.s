
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Object3"
; B%=P%
; [OPT pass

ProcessAliens:
  lda #process
  sta LoopC
  ldx UptoID

PrAli0:
  stx CurrId
  stx UptoID
  lda ObjSt,X
  bpl PrAli3

  jsr ObjectProcess   ; Move/Animate object
  jmp PrAli1

PrAli3:
  ; C64: the BBC burnt the time of plotting a sprite here (SpCompensate); not needed

PrAli1:
  jsr TryMe   ; See if vsync has occured, process me if true
  jsr TryStars   ; See if vsync has occured, process stars if so

  ldx UptoID
  lda ObjSt,X
  bpl PrAli4
  lda ObjInfo,X
  and #2
  beq PrAli7   ; If normal firepowered alien
  jsr rand
  and #7
  bne PrAli4
  beq PrAli5

PrAli7:
  lda level
  cmp #40
  bcc PrAli6
  cmp #52
  bcc PrAli8

  jsr rand
  and #$3F
  bne PrAli4   ; 1 in 64 chance (levels 52+)
  beq PrAli5

PrAli8:
  jsr rand
  and #$7F
  bne PrAli4   ; 1 in 128 chance (levels 40+)
  beq PrAli5

PrAli6:
  jsr rand
  bne PrAli4   ; 1 in 256 chance
PrAli5:
  jsr InitAlBomb   ; Try to init bomb (must be alive ID and on screen etc)
  ldx UptoID   ; Restore ID

PrAli4:
  inx
  cpx MaxAlID
  bcc PrAli2
  beq PrAli2
  jsr ProcessInit   ; Vital to keep everything in sync!
  ldx #1
  inc AlCounter   ; INC every time ALL the aliens are processed

PrAli2:
  dec LoopC
  bne PrAli0
  stx UptoID
  rts

; Approx. delay for 'putting' a 4 by 16 byte sprite

; ]

; PRINT"Object 3   from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
