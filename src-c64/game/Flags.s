
; Galaforce 2 ( BBC Micro ) from the original 6502 source code, adapted to assemble using beebasm

; (c) Kevin Edwards 1987-2021

; Twitter @KevEdwardsRetro


; REM SAVE"$.Galaforce2.Flags"
; B%=P%
; [OPT pass

LdFlagGra:
; OPT FNLoadDat1("Section.ObFlag",&40)
  .incbin "gen/ObFlag.bin"

LdMiniGra:
; OPT FNLoadDat1("Section.ObMiniShip",&10)
  .incbin "gen/ObMiniShip.bin"

FlPoleGra:
  .byte $00   ; was 0
  .byte $C0   ; was $88
  .byte $00   ; was 0
  .byte $C0   ; was $88
  .byte $00   ; was 0
  .byte $C0   ; was $88
  .byte $00   ; was 0
  .byte $C0   ; was $88

ShowFlags:
  lda level
  ldx #0
  ldy #30*8

ShowFlagsB:
  pha   ; Save 'level' value
  jsr xycalc
  sta temp1+1
  stx temp1
  tay
  txa
  clc
  adc #$40
  sta temp2
  bcc ShFl4
  iny
ShFl4:
  iny
  sty temp2+1

  pla
  beq ShFl0   ; RTS if 'level' = 0

  ldy #0
ShFl6:
  cmp #50
  bcc ShFl7
  sbc #50
  iny
  bcs ShFl6   ; Always

ShFl7:
  pha
  tya
  beq ShFl8
  ldx #$3F
  jsr ShFlGra   ; Show 'fifties'

ShFl8:
  pla
  ldy #0
ShFl1:
  cmp #10
  bcc ShFl2
  sbc #10
  iny
  bcs ShFl1   ; Always

ShFl2:
  pha
  tya
  beq ShFl3
  ldx #$2F
  jsr ShFlGra   ; Show 'tens'

ShFl3:
  pla
  cmp #5
  bcc ShFl5
  sbc #5
  pha
  ldx #$1F
  ldy #1
  jsr ShFlGra   ; Show 'fives'
  pla

ShFl5:
  tay
  beq ShFl0   ; RTS if no 'units'
  ldx #$F   ; drop through and display 'unit' flags

ShFlGra:
  stx temp4
  sty temp3+1
ShFlGr1:
  ldy #$F
  ldx temp4
ShFlGr0:
  lda LdFlagGra,X
  eor (temp1),Y
  sta (temp1),Y
  dex
  dey
  bpl ShFlGr0

  ldy #7
ShFlGr2:
  lda FlPoleGra,Y
  eor (temp2),Y
  sta (temp2),Y
  dey
  bpl ShFlGr2

  lda temp1
  clc
  adc #$10
  sta temp1
  bcc ShFlGr3
  inc temp1+1
ShFlGr3:
  lda temp2
  clc
  adc #$10
  sta temp2
  bcc ShFlGr4
  inc temp2+1
ShFlGr4:
  dec temp3+1
  bne ShFlGr1

ShFl0:
  rts

ShowLives:
  ldx #80-4
  ldy #30*8
  jsr xycalc
  sta temp1+1
  stx temp1

  ldx lives
  beq ShLi0
  dex
  beq ShLi0
ShLi3:
  ldy #$F
ShLi1:
  lda LdMiniGra,Y
  eor (temp1),Y
  sta (temp1),Y
  dey
  bpl ShLi1

  lda temp1
  sec
  sbc #$10
  sta temp1
  bcs ShLi2
  dec temp1+1
ShLi2:
  dex
  bne ShLi3

ShLi0:
  ldx smarts
  beq ShSm0

ShSm1:
  ldy #$F
ShSm2:
  lda SmBmbGra,Y
  eor (temp1),Y
  sta (temp1),Y
  dey
  bpl ShSm2
  lda temp1
  sec
  sbc #$10
  sta temp1
  bcs ShSm3
  dec temp1+1
ShSm3:
  dex
  bne ShSm1

ShSm0:
  rts

SmBmbGra:
  .byte $05   ; was 3
  .byte $17   ; was $17
  .byte $5A   ; was $3C
  .byte $7E   ; was $7E
  .byte $7A   ; was $7C
  .byte $5A   ; was $3C
  .byte $17   ; was $17
  .byte $05   ; was 3
  .byte $40   ; was 8
  .byte $50   ; was $C
  .byte $94   ; was $86
  .byte $B4   ; was $C6
  .byte $F4   ; was $CE
  .byte $94   ; was $86
  .byte $50   ; was $C
  .byte $40   ; was 8

; ]

; PRINT"Flags Etc. from &";~B%;" to &";~P%-1;" (";P%-B%;")"
; PAGE=PG%
; RETURN

; DEFFNLoadDat1(file$,size%)
; IFpass>=6 OSCLI"LOAD "+file$+" "+STR$~(O%)
; O%=O%+size%:P%=P%+size%
; =pass
