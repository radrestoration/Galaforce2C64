
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Rout2"
; B%=P%
; [OPT pass

InitLev:
  ldy level
  dey
  tya
  ldy #0
InLev0:
  cmp #MaxLev
  bcc InLev1
  iny
  sbc #MaxLev
  bcs InLev0   ; Always

InLev1:
  tax
  lda TSecLo,X
  sta SectAddr
  lda TSecHi,X
  sta SectAddr+1
  lda #0
  sta SectOff
  rts

AddScr:
  sta temp4
  lda #5
  sta temp4+1   ; Index to 'tens' column
AddSc0:
  ldx temp4+1
  lda temp4
  beq AddSc1
  clc
  adc score,X
  ldy #0
AddSc2:
  cmp #10
  bcc AddSc3
  iny
  sbc #10
  bcs AddSc2   ; Always
AddSc3:
  sta score,X
  sty temp4
  cpx #5
  bne AddSc4
  ldy Player
  ldx TPlyrX,Y
  dex
  dex
  dex
  dex   ; -4 from X to move to 'tens' position on screen
  ldy #0
  jsr PDigit
  jmp AddSc5

TPlyrX:
  .byte 24
  .byte 76

AddSc4:
  tay
  jsr PDig0
AddSc5:
  dec temp4+1
  bpl AddSc0
AddSc1:
  rts

PDigit:
  sta temp3
  jsr xycalc
  sta temp2+1
  stx temp2
  ldy temp3
PDig0:
  ldx TStIndx,Y
  ldy #15
PDig1:
  lda DigGra,X
  sta (temp2),Y
  dex
  dey
  bpl PDig1
  lda temp2
  sec
  sbc #16
  sta temp2
  bcs PDig2
  dec temp2+1
PDig2:
  rts

TStIndx:
  .byte $0F
  .byte $1F
  .byte $2F
  .byte $3F
  .byte $4F
  .byte $5F
  .byte $6F
  .byte $7F
  .byte $8F
  .byte $9F

ZeroInf:
  lda #0
ZeroI1:
  sta temp4+1
  tay
  lda #0
  ldx TPlyrX,Y
  ldy #0
  jsr PDigit
  ldx #6
  stx temp4   ; 6 (+1 above) zeros, Units is always 0!
ZeroI0:
  ldy #0
  jsr PDig0
  dec temp4
  bne ZeroI0
  lda temp4+1
  eor #1
  bne ZeroI1
  rts

ReadPlyr:
  ldx #PlyrSize-1
RePly1:
  lda Player
  bne RePly0
  lda Plyr1Inf,X
  jmp RePly2
RePly0:
  lda Plyr2Inf,X
RePly2:
  sta PlyrInf,X
  dex
  bpl RePly1
  rts

SavePlyrB:
  sta Player

SavePlyr:
  ldx #PlyrSize-1
SaPly1:
  lda PlyrInf,X
  ldy Player
  bne SaPly0
  sta Plyr1Inf,X
  jmp SaPly2
SaPly0:
  sta Plyr2Inf,X
SaPly2:
  dex
  bpl SaPly1
  rts

TLivX:
  .byte 34
  .byte 42

ShwLivB:
  sta Player
  jsr ReadPlyr

ShwLiv:
  ldy Player
  ldx TLivX,Y
  lda lives
  jsr TenUnit
  ldy #0
  jmp PDigit

HunTenUn:
  ldx #0
HuTeU0:
  cmp #100
  bcc TenUnit
  inx
  sbc #100
  bcs HuTeU0   ; Always

TenUnit:
  ldy #0
TenUn0:
  cmp #10
  bcc TenUn1
  iny
  sbc #10
  bcs TenUn0   ; Always
TenUn1:
  rts

; Event (the BBC vsync event routine): the C64 version is the raster interrupt in hal.s
EvExt:
  rts

TryStars:
  lda VSyncCnt
  bne EvExt   ; RTS
  lda #1
  sta VSyncCnt

MoveStars:
  ldy #16
  ldx WhichStar
  beq MveSta0
  dey
MveSta0:
  lda StarInfo+2,X
  eor (StarInfo,X)
  sta (StarInfo,X)
  lda StarInfo,X
  and #7
  cmp #6
  bcc MveSta1
  lda StarInfo,X
  adc #$39
  eor #$80
  sta StarInfo,X
  lda StarInfo+1,X
  adc #1
  sta StarInfo+1,X
  cmp #$7F   ; C64: the bitmap ends at $7F40 (the BBC's screen at $8000): below it the star goes on, else it starts again at the top
  bcc MveSta2
  bne MveSta4
  lda StarInfo,X
  cmp #$40
  bcc MveSta2
MveSta4:
  jsr AtTop
  jmp MveSta2

MveSta1:
  inc StarInfo,X
  inc StarInfo,X
MveSta2:
  lda StarInfo+2,X
  eor (StarInfo,X)
  sta (StarInfo,X)
  inx
  inx
  inx
  dey
  bne MveSta0

  ldx #16*3
  lda WhichStar
  beq MveSta3
  ldx #0
MveSta3:
  stx WhichStar
  rts

TStarByte:
  .byte $40   ; was 8
  .byte $10   ; was 4
  .byte $04   ; was 2
  .byte $01   ; was 1
  .byte $80   ; was $80
  .byte $20   ; was $40
  .byte $08   ; was $20
  .byte $02   ; was $10
  .byte $C0   ; was $88
  .byte $30   ; was $44
  .byte $0C   ; was $22
  .byte $03   ; was $11
  .byte $80   ; was $80
  .byte $10   ; was 4
  .byte $20   ; was $40
  .byte $03   ; was $11

InitStars:
  lda #0
  tax
  sta WhichStar
  sta VSyncCnt   ; Reset important star & Event related vars.
  sta temp1
  sta temp1+1
  lda #NumStars
  sta temp2
InSta0:
  jsr AtTop
  lda temp1
  clc
  adc StarInfo,X
  sta StarInfo,X
  lda temp1+1
  adc StarInfo+1,X
  sta StarInfo+1,X
  cmp #$7F   ; C64: the bitmap ends at $7F40 (25 rows of $140): a star further down starts again a field height higher
  bcc InSta1
  bne InSta2
  lda StarInfo,X
  cmp #$40
  bcc InSta1
InSta2:
  lda StarInfo,X
  sec
  sbc #<$1F40
  sta StarInfo,X
  lda StarInfo+1,X
  sbc #>$1F40
  sta StarInfo+1,X
InSta1:
  jsr rand
  and #7
  eor temp1
  clc
  adc #$40
  sta temp1
  lda temp1+1
  adc #1
  sta temp1+1
  jsr rand
  and #$F
  tay
  lda TStarByte,Y
  sta StarInfo+2,X
  eor (StarInfo,X)
  sta (StarInfo,X)
  inx
  inx
  inx
  dec temp2
  bne InSta0
  rts

AtTop:
  jsr rand
  and #1
  clc
  adc #>(ScrBase+$100)   ; BBC: $59 (ScrBase $5800 + $100): the stars start in the second character row
  sta StarInfo+1,X
  cmp #>(ScrBase+$200)
  beq AtTop0
  jsr rand
  and #$F8
  ora #$40
  bne AtTop1
AtTop0:
  jsr rand
  and #$78
AtTop1:
  sta StarInfo,X
  rts

MoveMeDelay:
  sta LoopA
MoMeD0:
  jsr ProcessMyBombs
  jsr TryStars
  jsr TryMe
  jsr OpKeys
  jsr spr_frame   ; C64: show the ship (and wait for the frame)
  ldx #$8F
  jsr check_key
  beq MoMeD1   ; Escape
  bit Demo
  bpl MoMeD2
  jsr spc_or_fire   ; C64: fire too
  beq MoMeD1
MoMeD2:
  dec LoopA
  bne MoMeD0
MoMeD1:
  rts

; ]

; PRINT"Routine 2  from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN
