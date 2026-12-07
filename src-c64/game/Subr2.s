
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Subr2"
; B%=P%
; [OPT pass

ProcessAlBombs:
  ldx #MaxAlBmb-1
PrAlB0:
  lda AlBmbSt,X
  bmi PrAlB1
PrAlB2:
  dex
  bpl PrAlB0
  rts

PrAlB1:
  lda AlBmbTyp,X
  bmi PrAlB4   ; If a fast bomb!
  lda counter
  lsr A
  bcs PrAlB2   ; Slow every other game loop

PrAlB4:
  jsr PlotBomb
  lda AlBmbY,X
  clc
  adc #8
  beq PrAlB3
  sta AlBmbY,X
  jsr PlotBomb
  jmp PrAlB2

PrAlB3:
  dec ActAlBombs
  lda #0
  sta AlBmbSt,X
  beq PrAlB2

PlotBomb:
  stx temp2   ; Save X
  ldy AlBmbY,X
  lda AlBmbX,X
  sec
  sbc #XExcess
  tax
  jsr xycalcG   ; C64: scaled as the sprites are
  sta temp1+1
  stx temp1
  ldx temp2
  lda AlBmbX,X
  lsr A
  bcs PlBmb0

  ldy #7
PlBmb1:
  lda (temp1),Y
  eor BombGra,Y
  sta (temp1),Y
  dey
  bpl PlBmb1
  rts

PlBmb0:
  ldy #7
PlBmb00:
  lda (temp1),Y
  eor BombGra0,Y
  sta (temp1),Y
  dey
  bpl PlBmb00
  ldy #9
  lda #$40   ; C64 pixel packing (the BBC's #8)
  eor (temp1),Y
  sta (temp1),Y
  rts

InitAlBomb:
  lda ObjSt+0
  bpl InABEx
  lsr A
  bcs InABEx
  lda ObjSt,X
  bpl InABEx   ; No bomb if alien ...
  lsr A
  bcs InABEx
  lda ObjInfo,X
  asl A
  bmi InABEx   ; Non-alien obj can't drop bombs
  and #8
  bne InABEx   ; If big alien, AND #8 not 4 (ASL A)

  lda level
  cmp #6
  bcs InABm4
  jsr rand
  bmi InABEx   ; Additional 50/50 chance of bomb for levels<6

InABm4:
  lda ObjX,X
  cmp #WindMinX
  bcc InABEx   ; Approx. boundary checks
  clc
  adc ObjXWid,X
  cmp #WindMaxX
  bcs InABEx
  lda ObjY,X
  cmp #$90
  bcs InABEx   ; No bombs if too far down screen
  cmp #8
  bcc InABEx   ; No bombs 'behind' score area

  ldy #MaxAlBmb-1
InABm0:
  lda AlBmbSt,Y
  bpl InABm1
  dey
  bpl InABm0

InABEx:
  rts

InABm1:
  inc ActAlBombs
  lda level
  cmp #11
  bcc InABm3   ; Slow bombs only, levels<11
  lda ObjY,X
  cmp #$48
  bcs InABm3   ; Slow bombs only if too far down screen
  jsr rand
  and #$F
  bne InABm3   ; For slow bomb 15 out of 16 times
  lda #$80
  bne InABm2   ; Always

InABm3:
  lda #0   ; Slow bomb value

InABm2:
  sta AlBmbTyp,Y   ; Bomb speed flag

  lda #$80
  sta AlBmbSt,Y
  lda ObjXWid,X
  lsr A
  clc
  adc ObjX,X
  sta AlBmbX,Y
  lda ObjY,X
  clc
  adc #7
  and #$F8
  sta AlBmbY,Y
  tya
  tax
  jmp PlotBomb

BombGra:
  .byte $30   ; was $44
  .byte $54   ; was $0E
  .byte $30   ; was $44
  .byte $30   ; was $44
  .byte $30   ; was $44
  .byte $30   ; was $44
  .byte $30   ; was $44
  .byte $30   ; was $44

BombGra0:
  .byte $03   ; was $11
  .byte $05   ; was $03
  .byte $03   ; was $11
  .byte $03   ; was $11
  .byte $03   ; was $11
  .byte $03   ; was $11
  .byte $03   ; was $11
  .byte $03   ; was $11

MeAlBmbCol:
  lda ObjSt+0
  bpl InABEx   ; RTS if I'm dead
  lsr A
  bcs InABEx
  ldx #MaxAlBmb-1

MeABmC0:
  lda AlBmbSt,X
  bpl MeABmC2

  lda ObjX+0
  sec
  sbc AlBmbX,X
  bcc MeABmC1   ; My X < BmbX
  bne MeABmC2   ; No X collision
  beq MeABmC4   ; Now see if Y is in collision

MeABmC1:
  eor #$FF
  adc #1
  cmp ObjXWid+0
  bcs MeABmC2   ; No X collision

MeABmC4:
  lda ObjY+0
  sec
  sbc AlBmbY,X
  bcs MeABmC3   ; My Y >= BmbY

  eor #$FF
  adc #1
  cmp #8
  bcs MeABmC2   ; No Y collision
  bcc MeABmC5   ; Always, has collided

MeABmC3:
  cmp ObjHei+0
  bcs MeABmC2   ; No Y collision

MeABmC5:
  jsr PlotBomb   ; Remove bomb that hit me
  dec ActAlBombs
  lda #0
  sta AlBmbSt,X
  lda #DDVal
  sta DieDelay
  jsr ExplNoB
  jsr flash_ship   ; C64
  jmp DestrAll   ; Kill ALL objs

MeABmC2:
  dex
  bpl MeABmC0
  rts

Extras:
  rts   ; C64: the BBC switched between wide and narrow screens with the 6845 here (f1/f5); to do

T6845val:
  .byte $7F
  .byte $28
  .byte $4F
  .byte $28   ; Mode 1 reg 0 to 3

  .byte $3F
  .byte $28
  .byte $31
  .byte $24   ; Mode 5 reg 0 to 3

Options:
  ldx #2
  ldy #2
  jsr vdu19   ; Colour 2 to green
  ldx #$AD
  jsr check_key
  bne Opti3   ; If C not pressed (Cheat key!)
  lda #49
  sta HighestLev   ; Allow access to levels upto 49!
  lda #1
  sta StrtLev

Opti3:
  jsr TryStars
  ldx #$B6
  jsr check_key
  beq Opti3   ; Wait until Return released

  ldy #18
  jsr pstring   ; Display 'options' information
  jsr OpShoFB   ; Show highest level
  jsr OpShoF   ; Show curr start level
Opti0:
  jsr fx19
  jsr TryStars
  ldx #3
  jsr OpKeysB   ; Check P S K and CTRL!
  ldx #$B6
  jsr check_key
  beq Opti1   ; Exit when Return pressed
  lda VSyncMast
  and #7
  bne Opti0   ; Drop through every 8th frame

  ldx #$C6
  jsr check_key
  bne Opti5   ; Cur Up
  jsr OpShoF   ; Erase last level
  jsr TryStars
  ldx StrtLev
  inx
  cpx HighestLev
  bcc Opti2
  beq Opti2
Opti4:
  ldx #1
Opti2:
  stx StrtLev
  jsr OpShoF   ; Show new level
  jmp Opti0

Opti5:
  ldx #$D6
  jsr check_key
  bne Opti0   ; Cur Down
  jsr OpShoF
  jsr TryStars
  ldx StrtLev
  dex
  bne Opti2
  ldx HighestLev
  bne Opti2

Opti1:
  jsr TryStars
  ldx #$B6
  jsr check_key
  beq Opti1   ; Return release

  ldy #18
  jsr pstring   ; Erase 'options' information
  jsr OpShoFB   ; Erase highest level reached flags

; Drop through and erase start level flags

OpShoF:
  lda StrtLev
  ldx #28
  ldy #19*8
  jmp ShowFlagsB   ; start level

OpShoFB:
  lda HighestLev
  ldx #28
  ldy #13*8
  jmp ShowFlagsB   ; highest lev reached

; ]

; PRINT"Subr. 2    from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%:RETURN
