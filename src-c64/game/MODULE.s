
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Module"

; P%=&900:O%=&800:B%=P%
; [OPT pass

; Re-map EQUS strings for this file - reset below!

pstring:
  lda strptab,Y
  sta temp3
  lda strptab+1,Y
  sta temp3+1

pst6:
  ldy #0
  lda (temp3),Y
pst8:
  cmp #$FF
  bne pst7
  rts   ; Exit if X coord=&FF, end of string list

pst7:
  and #$7F
  tax   ; Remove B7 'new item' flag
  iny
  lda (temp3),Y
  tay   ; Y coord
  and #3
  sta temp5+2
  tya
  and #$F8
  tay
  jsr xycalc
  sta temp2+1
  stx temp2

  ldy #2
  lda (temp3),Y   ; Colour byte
  and #$88
  jsr bbcmask   ; C64: the colour as C64 multicolour bits of the first pixel ($88 white -> $C0, $80 -> $80, $08 -> $40)
  sta temp4+1
  sta temp5
  ldx temp5+2
  beq pst5
pst0:
  lsr temp5   ; (a pixel is two bits on the C64)
  lsr temp5
  dex
  bne pst0

pst5:
  lda temp3
  clc
  adc #3
  sta temp3   ; Skip over X,Y,colour fields
  bcc charloc
  inc temp3+1

charloc:
  jsr TryStars
  ldy #0
  lda (temp3),Y
  bmi pst8   ; Note Y=0 when taken!
  sta temp4
  ldx #>CharSet
  asl A
  asl A
  adc temp4
  bcc pst1
  inx
  clc
pst1:
  adc #<CharSet
  bcc pst2
  inx
pst2:
  sta charbase+1
  stx charbase+2
  ldx #0
charbase:
  lda $FFFF,X
  sta temp5+1
  ldy #7
pst3:
  asl temp5+1
  bcc pst4
  lda temp5
  eor (temp2),Y
  sta (temp2),Y
pst4:
  dey
  bpl pst3
  jsr pst_pixright
  inx
  cpx #5
  bne charbase
  jsr pst_pixright
  inc temp3
  bne charloc
  inc temp3+1
  jmp charloc

pst_pixright:
  lsr temp5   ; (a pixel is two bits on the C64)
  lsr temp5
  inc temp5+2
  lda temp5+2
  cmp #4
  bcc pst_pr0

  lda #0
  sta temp5+2
  lda temp4+1
  sta temp5
  lda temp2
  adc #7
  sta temp2
  bcc pst_pr0
  inc temp2+1
pst_pr0:
  rts

strptab:
  .word (TxMainTit) .bitand $FFFF
  .word (TxGetRdy) .bitand $FFFF
  .word (TxPlayer) .bitand $FFFF
  .word (TxGamOvr) .bitand $FFFF
  .word (TxEntry) .bitand $FFFF
  .word (TxChar) .bitand $FFFF
  .word (TxNewHigh) .bitand $FFFF
  .word (TxBestScr) .bitand $FFFF
  .word (TxOptChr) .bitand $FFFF
  .word (TxStrtLev) .bitand $FFFF

TxMainTit:
  .byte 1
  .byte <(7*8+1)
  .byte $88
  .byte 34, 34, 35, 0, 45, 41, 35, 50, 47, 0, 20, 16, 52, 40, 0, 33, 46, 46, 41, 54, 37, 50, 51, 33, 50, 57

  .byte <($80+16)
  .byte <(10*8+0)
  .byte $80
  .byte 34, 57, 0, 43, 37, 54, 41, 46, 0, 37, 36, 55, 33, 50, 36, 51

  .byte <($80+24)
  .byte <(17*8+0)
  .byte $08
  .byte 8, 35, 9, 0, 45, 45, 56, 56, 41

  .byte <($80+11)
  .byte <(19*8+2)
  .byte $08
  .byte 36, 37, 54, 37, 44, 47, 48, 45, 37, 46, 52, 0, 54, 37, 50, 51, 41, 47, 46   ; CopyName$

TxPresSpc:
  .byte <($80+10)
  .byte <(22*8+1)
  .byte $88
  .byte 48, 50, 37, 51, 51, 0, 51, 48, 33, 35, 37, 0, 52, 47, 0, 51, 52, 33, 50, 52
  .byte $FF

; C64: the port's credit (X, row * 8 + pixel shift, colour, characters - 32), centred; one line would be a pixel too wide
TxPort:
  .byte 22
  .byte <(12*8+3)
  .byte $80
  .byte 35, 22, 20, 0, 48, 47, 50, 52, 0, 34, 57   ; C64 PORT BY

  .byte <($80+16)
  .byte <(14*8+3)
  .byte $80
  .byte 50, 33, 36, 0, 50, 37, 51, 52, 47, 50, 33, 52, 41, 47, 46   ; RAD RESTORATION
  .byte $FF

TxGetRdy:
  .byte 26
  .byte <(6*8+1)
  .byte $88
  .byte 39, 37, 52, 0, 50, 37, 33, 36, 57

  .byte <($80+12)
  .byte <(14*8+0)
  .byte $08
  .byte 37, 46, 52, 37, 50, 41, 46, 39, 0, 39, 33, 44, 33, 56, 57, 0
TxGalax:
  .byte 16, 16, 16

TxPlayer:
  .byte <($80+28)
  .byte <(8*8+1)
  .byte $80
  .byte 48, 44, 33, 57, 37, 50, 0
TxPlyr:
  .byte 0
  .byte $FF

TxGamOvr:
  .byte 26
  .byte <(6*8+1)
  .byte $88
  .byte 39, 33, 45, 37, 0, 47, 54, 37, 50
  .byte $FF

TxEntry:
  .byte 0
  .byte <(6*8+0)
  .byte $88
  .byte 17
  .byte <('.'-32)
TxEnt0:
  .byte <($80+6)
  .byte <(6*8+0)
  .byte $80
  .byte 17, 18, 19, 20, 21, 22, 23
TxEnt1:
  .byte <($80+28)
  .byte <(6*8+0)
  .byte $08
  .byte 17, 18, 19, 20, 21, 22, 23, 24, 25, 16, 17, 18, 19, 20, 21, 22
  .byte $FF

TxChar:
  .byte 28
  .byte <(6*8+0)
  .byte $08
  .byte 0
  .byte $FF

TxNewHigh:
  .byte 14
  .byte <(5*8+2)
  .byte $88
  .byte 33, 0, 46, 37, 55, 0, 40, 41, 39, 40, 0, 51, 35, 47, 50, 37, 1

  .byte <($80+14)
  .byte <(6*8+1)
  .byte $08
  .byte 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13

  .byte <($80+14)
  .byte <(22*8+0)
  .byte $08
  .byte 8, 37, 46, 52, 37, 50, 0, 57, 47, 53, 50, 0, 46, 33, 45, 37, 9
  .byte $FF

TxBestScr:
  .byte 8
  .byte <(5*8+1)
  .byte $80
  .byte 52, 47, 36, 33, 57, 7, 51, 0, 34, 37, 51, 52, 0, 38, 41, 39, 40, 52, 37, 50, 51

  .byte <($80+8)
  .byte <(6*8+1)
  .byte $88
  .byte 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13, 29, 13

  .byte <($80+4)
  .byte <(22*8+0)
  .byte $88
  .byte 8, 45, 47, 50, 37, 0, 52, 50, 33, 41, 46, 37, 37, 51, 0, 50, 37, 49, 53, 41, 50, 37, 36, 9
  .byte $FF

TxOptChr:
  .byte 0
  .byte <(31*8+0)
  .byte $88
  .byte 33
  .byte $FF

TxStrtLev:
  .byte 6
  .byte <(5*8+0)
  .byte $80
  .byte 48, 50, 37, 51, 51, 0, 35, 53, 50, 51, 47, 50, 0, 53, 48, 15, 36, 47, 55, 46, 0, 52, 47

  .byte <($80+12)
  .byte <(7*8+3)
  .byte $80
  .byte 33, 44, 52, 37, 50, 0, 51, 52, 33, 50, 52, 0, 39, 33, 44, 33, 56, 57

  .byte <($80+0)
  .byte <(11*8+0)
  .byte $88
  .byte 38, 53, 50, 52, 40, 37, 51, 52
  .byte <($80+0)
  .byte <(13*8+0)
  .byte $88
  .byte 39, 33, 44, 33, 56, 57
  .byte <($80+0)
  .byte <(15*8+0)
  .byte $88
  .byte 50, 37, 33, 35, 40, 37, 36

  .byte <($80+0)
  .byte <(18*8+0)
  .byte $88
  .byte 51, 52, 33, 50, 52
  .byte <($80+0)
  .byte <(20*8+0)
  .byte $88
  .byte 39, 33, 44, 33, 56, 57

  .byte <($80+16)
  .byte <(26*8+0)
  .byte $08
  .byte 8, 50, 37, 52, 53, 50, 46, 0, 52, 47, 0, 37, 56, 41, 52, 9
  .byte $FF

HSBase:
  .byte 16, 16, 23, 21, 16, 16, 16, 33, 36, 54, 33, 46, 35, 37, 36, 0, 52, 50, 33, 41, 46, 37, 50
  .byte 16, 16, 21, 16, 16, 16, 16, 46, 47, 54, 41, 35, 37, 0, 52, 50, 33, 41, 46, 37, 50, 0, 0
  .byte 16, 16, 20, 16, 16, 16, 16, 33, 36, 54, 33, 46, 35, 37, 36, 0, 48, 41, 44, 47, 52, 0, 0
  .byte 16, 16, 19, 16, 16, 16, 16, 35, 47, 45, 48, 37, 52, 37, 46, 52, 0, 48, 41, 44, 47, 52, 0
  .byte 16, 16, 18, 16, 16, 16, 16, 46, 47, 54, 41, 35, 37, 0, 48, 41, 44, 47, 52, 0, 0, 0, 0
  .byte 16, 16, 17, 16, 16, 16, 16, 52, 50, 33, 41, 46, 37, 37, 0, 0, 0, 0, 0, 0, 0, 0, 0

SoundFx:
  bit Demo
  bmi Soun0
  bit NoFx
  bmi Soun0
  bit FSound
  bpl Soun0
  jmp sfx_play   ; C64: hal.s (the BBC used osword 7, the envelope + sound call)
Soun0:
  rts

PlayTune:
  bit Demo
  bmi PlTu0
  tya
  pha
  jsr flush
  pla
  tay
  jmp tune_play   ; C64: hal.s
PlTu0:
  rts


; Re-map Back to normal ASCII

; ]
; PRINT"Module     from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; IFP%>=(&900+modu%) PRINT'"Module overlow!":VDU7,7:END
; P%=objstrt%:O%=&800+modu%
; PAGE=PG%
; RETURN

; DEF FNmyascii(oldasc$)
; IF pass>4 O%=O%+LEN(oldasc$):P%=P%+LEN(oldasc$):=pass
; FORL%=1TOLEN(oldasc$)
; ?(O%+L%-1)=ASC(MID$(oldasc$,L%,1))-32
; NEXT
; O%=O%+LEN(oldasc$)
; P%=P%+LEN(oldasc$)
; =pass

